-- Production record of migration `pp_cleanup_schedule_dry_run` (applied 28 Nov 2026, version 20261128194655).
-- Daily REPORT-ONLY cleanup at 03:17 UTC. pp.cleanup(true) deletes nothing: it only logs counts to pp.cleanup_runs.
-- Active deletion (pp.cleanup(false)) is NOT scheduled; it needs Hussam's separate approval (docs/CLEANUP_ACTIVATION.md).
-- Disable: select cron.unschedule('pp-cleanup-dry-run');
-- Databases without pg_cron (local test databases, CI) skip the schedule instead of failing.
do $do$
begin
  if not exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    raise notice 'pg_cron not available: daily report-only cleanup not scheduled';
    return;
  end if;
  create extension if not exists pg_cron;
  if not exists (select 1 from cron.job where jobname = 'pp-cleanup-dry-run') then
    perform cron.schedule('pp-cleanup-dry-run', '17 3 * * *', 'select pp.cleanup(true)');
  end if;
end
$do$;
