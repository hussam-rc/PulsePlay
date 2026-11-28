# Cleanup job: production configuration and activation

## Current production configuration (28 Nov 2026)

| Item | State |
|---|---|
| Function | `pp.cleanup(p_dry_run boolean default true, p_batch int default 5000)`; covers rooms, lobby, players, answers, **open answers** and **projector tokens** of expired, idle rooms, plus old rate-limit and AI counters |
| Schedule | `pg_cron` job **`pp-cleanup-dry-run`**, daily **03:17 UTC**, command **`select pp.cleanup(true)`** (report-only) |
| Applied as | migration `pp_cleanup_schedule_dry_run` (production version 20261128194655; repo `supabase/migrations/20261128_0300_pp_cleanup_schedule_dry_run.sql`) |
| Active deletion | **Off.** No job calls `pp.cleanup(false)`. Needs Hussam's separate, dated approval |
| Run log | `pp.cleanup_runs`: run id, start/finish, `dry_run`, **counts only** (never answer text, names or tokens) |
| Health | `pp.cleanup_health.stale` is true when no *real* run finished in 36 h. While report-only, `stale = true` is **expected** and is not an alarm |

### Report-only vs active deletion

| | Report-only (dry run) | Active deletion |
|---|---|---|
| Call | `pp.cleanup(true)` (also the default: `pp.cleanup()`) | `pp.cleanup(false)` |
| Changes data | **No.** Counts what would be deleted | **Yes, permanently.** Only a whole-project backup restore brings rows back |
| Logged | counts, `dry_run = true` | counts, `dry_run = false` |
| Scheduled in production | **Yes** (`pp-cleanup-dry-run`) | **No** |
| How to enable | `supabase/manual/pp_cleanup_schedule.sql` (idempotent) | `supabase/manual/pp_cleanup_enable_deletion.sql`, only after approval |

Until active deletion is approved, a room whose host never pressed *End* keeps its data (including open-answer text) until it expires and the next room is created (room creation purges expired rooms), or until a real cleanup runs.

### Safeguards against accidental activation

- `pp_cleanup_schedule.sql` schedules only `pp.cleanup(true)` and then **fails** if any scheduled job calls cleanup in any other form.
- `pp_cleanup_enable_deletion.sql` refuses to run unless, in the same session, the operator sets **today's UTC date** with `set pp.cleanup_deletion_approved_on = 'YYYY-MM-DD';` (that line is deliberately not in the file) **and** at least 7 report-only runs were logged in the last 10 days. Copying or re-running the file alone always fails and changes nothing.
- CI (`web/tests/cleanupSafety.test.ts`) fails if any SQL file in the repo schedules cleanup in a form other than `pp.cleanup(true)` (except the guarded activation script), if a migration calls `pp.cleanup(false)`, or if the activation script loses its guards.

### Check, stop, switch

- Check: `select jobname, schedule, command, active from cron.job where command ilike '%pp.cleanup%';` (expected: one row, `pp-cleanup-dry-run`, `select pp.cleanup(true)`).
- Last reports: `select id, started_at, dry_run, counts from pp.cleanup_runs order by id desc limit 7;`
- Stop: `select cron.unschedule('pp-cleanup-dry-run');`
- Switch to active deletion (after approval): see the header of `supabase/manual/pp_cleanup_enable_deletion.sql`. Undo: `select cron.unschedule('pp-cleanup');` then run `pp_cleanup_schedule.sql`.

---

## Original recommendation (25 Nov 2026)

**Recommendation: activate in two stages, starting with a 7-day dry-run period. There is no urgency.** Production currently has nothing to clean up, so the job's value is preventive: it stops abandoned rooms (host closed the tab without ending) and counters from piling up as usage grows.

## What I verified

| Check | Result | How |
|---|---|---|
| Daily backups | Included in the Pro plan, **7 days** of daily backups (Supabase docs). Whether backups have actually run for this project, which was created on 23 Nov, is **not visible to me**. | docs.supabase.com/guides/platform/backups |
| Point-in-time recovery | Paid add-on (about USD 100/month for 7 days; needs at least the Small compute add-on). Whether it is enabled here is **not verified**; I have no tool that reads add-ons. Probably off. | same + Management API not reachable from here |
| Retention periods | Rooms: deleted only when expired more than 1 h ago (rooms expire 24 h after creation) **and** no phase change for 2 h. Rate-limit windows: 1 day. AI counters: 2 days. Run log: 90 days. | `20261125_0100_pp_cleanup.sql` |
| Deletion boundaries | Production has exactly four foreign keys into rooms/players: `session_secrets`, `lobby`, `players` → `sessions`; `responses` → `players`. All room-owned. The job deletes them explicitly, child first, and never touches summaries, audit log, games, organisations or accounts. | read-only query on production |
| Dry run on production | **0** rooms, **0** lobby rows, **0** players, **0** answers, **0** rate-limit windows, **0** AI counters would be deleted. 1 active room and 4 anonymous summaries would be kept. | read-only query equivalent to `pp.cleanup(true)`, 25 Nov 00:01 UTC; nothing installed |
| Monitoring | `pp.cleanup_runs` (one row per run), Postgres `LOG` line per run, `pp.cleanup_health.stale` turns true when no real run finished within 36 h. | tested (17 checks) |
| Rollback | Stop: `select cron.unschedule('pp-cleanup-dry-run');` (report-only job; an active-deletion job would be `pp-cleanup`). Remove: drop view, function, table (3 statements). **Deleted rows cannot be restored by rollback**; only a project restore from a backup brings them back, which restores the *whole* database to that moment and causes downtime. | docs/CLEANUP.md |

## Why the residual risk is acceptable

Everything the job deletes is already unusable: expired rooms cannot be joined, read or played through the API. Players keep their private results on their own phones, not in these tables. Summaries used for insights are untouched. In the worst case (a bug), what is lost is abandoned room data that the product already treats as gone.

## Proposed activation (each step needs your go)

1. **Install, dry-run only:** apply `20261125_0100_pp_cleanup.sql` (creates function, log table, health view; deletes nothing) and schedule a **daily dry run** (`select pp.cleanup(true)`), 03:17 UTC. Review the logged counts after 7 days.
2. **Real runs:** switch the schedule to `pp.cleanup(false)` if the dry-run counts match expectations.
3. **Before step 2, please check in the dashboard** (Database → Backups) that daily backups are listed, and decide whether point-in-time recovery is worth its cost for PulsePlay. For this job alone I do not think it is necessary.

## Also noticed

The Supabase project's display name is now **"pulseplay-development"** (it was created as "pulseplay"). If this project is meant to be production, consider renaming it back to avoid confusion. If a separate production project is planned, the cleanup job should be activated there, not here.

## Status log

- **25 Nov 2026, 01:25 UTC:** stage 1 install applied to production with Hussam's approval (`pp_cleanup`: function, run log, health view; deletes nothing by itself). One manual report-only run (run 1): 0 rooms, players, answers or counters to delete; 1 active room kept. Verified that `anon` and `authenticated` cannot execute `pp.cleanup` or read `pp.cleanup_runs` / `pp.cleanup_health`.
- ~~Not yet done: the daily report-only schedule.~~ Done on 28 Nov (see below).
- **25 Nov 2026:** Hussam confirmed daily backups are listed in the dashboard, and that `pulseplay-development` is the only (and therefore production) project. Point-in-time recovery remains off; not needed for this job.
- **28 Nov 2026, 19:47 UTC:** with Hussam's approval (Open Answer release, Phase B), `pg_cron` installed and the daily **report-only** job `pp-cleanup-dry-run` scheduled (`select pp.cleanup(true)`, 03:17 UTC). Manual report-only run 2: all counts 0, no active rooms. The cleanup now also covers open answers and projector tokens (migration `pp_open_answers`). Active deletion stays off.
- **28 Nov 2026:** repo aligned with production (`20261128_0300_pp_cleanup_schedule_dry_run.sql`); `supabase/manual/pp_cleanup_schedule.sql` changed from `pp.cleanup(false)` to report-only with a safety check; guarded `pp_cleanup_enable_deletion.sql` and CI guard added.
