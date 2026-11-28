// Guards against accidentally scheduling ACTIVE deletion through a copied or edited script.
// Rule: any SQL in the repo that schedules pp.cleanup must schedule the report-only form, pp.cleanup(true).
// The single exception is supabase/manual/pp_cleanup_enable_deletion.sql, which must keep its dated-approval guard.
import { describe, expect, it } from 'vitest';

const files = import.meta.glob('../../supabase/**/*.sql', { query: '?raw', import: 'default', eager: true }) as Record<string, string>;
const ENABLE = '../../supabase/manual/pp_cleanup_enable_deletion.sql';
const stripComments = (s: string) => s.replace(/--[^\n]*/g, '');
const scheduled = (s: string) => [...stripComments(s).matchAll(/cron\.schedule\s*\(([^;]*)/gi)].map(m => m[1]);

describe('cleanup scheduling safety', () => {
  it('finds the SQL files', () => {
    expect(Object.keys(files).length).toBeGreaterThan(20);
    expect(files[ENABLE]).toBeDefined();
  });
  it('schedules only report-only cleanup, except in the guarded activation script', () => {
    const bad: string[] = [];
    for (const [path, sql] of Object.entries(files)) {
      if (path === ENABLE) continue;
      for (const call of scheduled(sql)) if (/pp\.cleanup/i.test(call) && !/pp\.cleanup\(\s*true\s*\)/i.test(call)) bad.push(`${path}: ${call.trim()}`);
    }
    expect(bad).toEqual([]);
  });
  it('never runs active deletion from a migration', () => {
    const bad = Object.entries(files).filter(([p, sql]) => p.includes('/migrations/') && /pp\.cleanup\(\s*false/i.test(stripComments(sql))).map(([p]) => p);
    expect(bad).toEqual([]);
  });
  it('keeps the dated-approval and dry-run-history guards in the activation script, before anything is scheduled', () => {
    const sql = stripComments(files[ENABLE]);
    const guard = sql.indexOf("current_setting('pp.cleanup_deletion_approved_on', true)");
    const refuse = sql.indexOf('raise exception');
    const history = sql.indexOf('from pp.cleanup_runs where dry_run');
    const schedule = sql.search(/cron\.schedule\s*\(/i);
    expect(guard).toBeGreaterThan(-1);
    expect(history).toBeGreaterThan(-1);
    expect(refuse).toBeGreaterThan(guard);
    expect(schedule).toBeGreaterThan(history);
    expect(sql).not.toMatch(/^\s*set\s+pp\.cleanup_deletion_approved_on/im); // the approval is never stored in the file
  });
  it('the report-only schedule script checks that every scheduled cleanup job is report-only', () => {
    const sql = files['../../supabase/manual/pp_cleanup_schedule.sql'];
    expect(sql).toContain("'select pp.cleanup(true)'");
    expect(sql).toMatch(/is not report-only/);
  });
});
