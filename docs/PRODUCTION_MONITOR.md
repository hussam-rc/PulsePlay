# PulsePlay production monitor (read-only, aggregates only)

Status (28 Nov 2026): **runbook only, not scheduled.** Creating a daily scheduled task was refused by the agent session's safety check. It can be scheduled after Hussam allows it, or run by hand. Until then there is **no ongoing monitoring**; the one-off check below was run on 28 Nov.

## Rules

- Production project `uowmfxqrbwxfklvywcac` only; verify first. Never Academy or RotaPot.
- Read only: no writes, no `pp.cleanup` call, no cron or function changes.
- Privacy: counts and timings only. Never select answer text (`pp.open_answers.body`), nicknames, tokens or hashes, IP addresses, user agents, emails or user ids. Group log messages by SQL state, never quote them.

## Checks (last 24 h)

| # | Check | How | Flag when |
|---|---|---|---|
| 1 | API health and latency | `edge_logs`: per RPC (`pp_open_submit`, `pp_screen_state`, `pp_screen_token`, `pp_host_command`, `pp_host_state`, `pp_state`, `pp_my_state`, `pp_join`, `pp_submit`, `pp_create_session`) calls, 4xx, 5xx, p50/p95/max of `response.origin_time` | any 5xx; p95 > 500 ms (n ≥ 20) |
| 2 | Failed moderation | `pp_host_command` 4xx share | > 10 % (n ≥ 20) |
| 3 | Projector sync | `pp_screen_state` 4xx share and p95 | > 5 % or p95 > 500 ms (n ≥ 20) |
| 4 | Database errors | `postgres_logs` ERROR/FATAL by `parsed.sql_state_code` and `parsed.user_name` | non-P0001 errors from `authenticator`/`anon`/`authenticated`; any FATAL. P0001 from `authenticator` are normal app refusals (count only) |
| 5 | Cleanup schedule | `select jobname, schedule, command, active from cron.job where command ilike '%pp.cleanup%'` | anything other than one active `pp-cleanup-dry-run` running `select pp.cleanup(true)` (**critical**) |
| 6 | Cleanup health | latest `pp.cleanup_runs` with `dry_run` | none finished in the last 26 h. `pp.cleanup_health.stale = true` is expected while report-only |
| 7 | Retention of answer text | `count(*)` of `pp.open_answers` (and `pp.screen_tokens`) joined to `pp.sessions` with `expires_at < now() - 2 h` | > 0 (expected while report-only); **critical** if rooms expired > 48 h ago |
| 8 | Security advisors | `get_advisors security` | any lint beyond the baseline: `rls_enabled_no_policy`, security-definer findings for the public `pp_*`/`egocheck_*` RPCs, leaked-password protection |
| 9 | Edge Functions | `list_edge_functions` | version/status other than `publish` v4, `draft-questions` v4, `invite-email` v1, all ACTIVE |

## One-off check, 28 Nov 2026 (19:21–20:40 UTC, release window)

| Check | Result |
|---|---|
| API | 0 × 5xx. 14 × 4xx, all from the deliberate negative tests of the acceptance run (projector token refused for 7 host commands, wrong screen tokens, anonymous access to a private game, one expired sign-in) |
| Latency (server) | p95: `pp_open_submit` 36 ms, `pp_screen_state` 42 ms, `pp_host_command` 24 ms, `pp_host_state` 34 ms, `pp_my_state` 38 ms; max 153 ms |
| Database errors | only expected app refusals (P0001) and the acceptance test's own rolled-back checks; no FATAL |
| Cleanup | job `pp-cleanup-dry-run`, `select pp.cleanup(true)`, active; manual report-only run 2 logged |
| Retention | after the acceptance room ended: 0 open answers, 0 projector tokens, 0 rooms |
| Advisors | baseline only |
