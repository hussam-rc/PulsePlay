-- !!! ACTIVE DELETION. DO NOT RUN WITHOUT HUSSAM'S EXPLICIT, DATED APPROVAL. !!!
-- Switches the daily cleanup from report-only (pp.cleanup(true)) to active deletion (pp.cleanup(false)).
-- Active deletion permanently removes expired, idle rooms with their lobby names, player tokens, answers, open answers
-- and projector tokens, plus old rate-limit and AI counters. Deleted rows cannot be restored except by restoring the
-- whole project from a backup. See docs/CLEANUP_ACTIVATION.md.
--
-- Guard: this script refuses to run unless, in the SAME session, the operator first sets today's date (UTC) as the
-- approval date. Copying or re-running this file alone always fails. The approval line is deliberately NOT in this file:
--
--     set pp.cleanup_deletion_approved_on = 'YYYY-MM-DD';   -- today's UTC date, only after Hussam approved in writing
--
-- It also refuses unless at least 7 report-only runs were logged in the last 10 days, so the counts were reviewed.
-- Undo (back to report-only): select cron.unschedule('pp-cleanup');  then run supabase/manual/pp_cleanup_schedule.sql.

do $do$
declare approved text := current_setting('pp.cleanup_deletion_approved_on', true); dry int;
begin
  if approved is null or approved !~ '^\d{4}-\d{2}-\d{2}$' or approved::date <> (now() at time zone 'utc')::date then
    raise exception 'Refused: active deletion needs today''s dated approval (set pp.cleanup_deletion_approved_on = ''%'') in this session. Nothing was changed.',
      to_char(now() at time zone 'utc', 'YYYY-MM-DD');
  end if;
  select count(*) into dry from pp.cleanup_runs where dry_run and finished_at > now() - interval '10 days';
  if dry < 7 then
    raise exception 'Refused: only % report-only runs in the last 10 days (need 7). Nothing was changed.', dry;
  end if;
  if exists (select 1 from cron.job where jobname = 'pp-cleanup-dry-run') then perform cron.unschedule('pp-cleanup-dry-run'); end if;
  if not exists (select 1 from cron.job where jobname = 'pp-cleanup') then
    perform cron.schedule('pp-cleanup', '17 3 * * *', 'select pp.cleanup(false)');
  end if;
  raise notice 'Active deletion scheduled (job pp-cleanup) with approval dated %.', approved;
end
$do$;

select jobname, schedule, command, active from cron.job where command ilike '%pp.cleanup%';
