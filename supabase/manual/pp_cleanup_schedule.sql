-- REPORT-ONLY daily cleanup (dry run). Deletes nothing. Safe to re-run.
-- This is what production runs since 28 Nov 2026 (migration pp_cleanup_schedule_dry_run, job 'pp-cleanup-dry-run').
--
--   pp.cleanup(true)  = report only: counts what WOULD be deleted, writes counts to pp.cleanup_runs, deletes nothing.
--   pp.cleanup(false) = ACTIVE DELETION. Never scheduled by this script. See docs/CLEANUP_ACTIVATION.md and
--                       supabase/manual/pp_cleanup_enable_deletion.sql (guarded; needs Hussam's dated approval).
--
-- Requires pg_cron. Daily at 03:17 UTC.
-- Stop:   select cron.unschedule('pp-cleanup-dry-run');
-- Check:  select jobname, schedule, command, active from cron.job where command ilike '%pp.cleanup%';

create extension if not exists pg_cron;

do $do$
begin
  if not exists (select 1 from cron.job where jobname = 'pp-cleanup-dry-run') then
    perform cron.schedule('pp-cleanup-dry-run', '17 3 * * *', 'select pp.cleanup(true)');
  end if;
end
$do$;

-- Safety check: every scheduled cleanup job must be report-only. Fails loudly otherwise (nothing is changed by the check).
do $do$
declare bad text;
begin
  select string_agg(jobname || ': ' || command, '; ') into bad
  from cron.job where command ilike '%pp.cleanup%' and command !~* 'pp\.cleanup\(\s*true\s*\)';
  if bad is not null then
    raise exception 'A scheduled cleanup job is not report-only: %. Report-only jobs must call pp.cleanup(true).', bad;
  end if;
end
$do$;

select jobname, schedule, command, active from cron.job where command ilike '%pp.cleanup%';
