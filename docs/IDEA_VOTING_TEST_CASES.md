# PulsePlay Idea Voting: test cases (release 1)

Status: **test plan only, no code.** Written against [IDEA_VOTING_SPEC.md](IDEA_VOTING_SPEC.md). Every case names the milestone that must make it pass and the suite it belongs to:
- **SQL**: `supabase/tests/idea_voting_test.sql`, run in CI on an ICU database
- **VT**: Vitest
- **E2E**: Playwright, CI
- **PROD**: production acceptance with simulated participants, rolled back or disposable
- **DEV**: real devices

## Schema and scoring (M1)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-S1 | VT | Minimal `ideas` activity | Parses; defaults dots 3, maxPerIdea 2, allowSelf true, showLive false, maxResponses 2, display wall, moderation approve |
| T-S2 | VT | `maxPerIdea` 4 with `dots` 3 | Validation error |
| T-S3 | VT | `moderation: 'live'`; `dots: 8` | Warnings (not errors) |
| T-S4 | VT | The three schema copies | Identical `IdeasActivity` definition (parity test) |
| T-S5 | VT + SQL | Experience with a quiz question and an `ideas` question | Score total counts only the quiz; `ideas` never appears in result bands or `_player_stats` |
| T-S6 | VT | `KNOWN_ACTIVITY_TYPES` and `timingOf` | Include `ideas`; `submitSec 0` → open until closed |
| T-S7 | VT | Existing experiences (all templates, Ego Check banks) | Still validate unchanged |

## Database: collect and moderate, reused (M2)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-C1 | SQL | Submit to an `ideas` question | `ok`; stored in `open_answers` with key, flags and status, as for `open` |
| T-C2 | SQL | Limits: too long, link, third idea when max is 2, same idea twice | `too_long`, `link`, `limit`, `duplicate` |
| T-C3 | SQL | Blocked words: plain, with Arabic vowel marks, leetspeak, markup | Held (`pending`, flagged, reason `word`/`markup`), even in live moderation |
| T-C4 | SQL | Approve, remove, "show all" | Same behaviour as Open Answer; "show all" never approves flagged ideas |
| T-C5 | SQL | Submitting to `open` and `ideas` in the same room | Each limited to its own activity |

## Database: voting (M2)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-V1 | SQL | Vote before `idea_vote_open` | `not_open` |
| T-V2 | SQL | Valid set `{a:2, b:1}` | `ok`, used 3, left 0 |
| T-V3 | SQL | Same set sent twice (retry) | `ok`; still one row per idea; totals unchanged (idempotent) |
| T-V4 | SQL | Change `{a:2,b:1}` → `{c:1}` | Old votes gone; totals reflect only `{c:1}` |
| T-V5 | SQL | Sum 4 with 3 dots | `too_many`; previous set unchanged |
| T-V6 | SQL | 3 dots on one idea (max 2) | `too_many_on_one`; previous set unchanged |
| T-V7 | SQL | Vote for a pending, removed or other-room idea, or a non-uuid | `invalid` |
| T-V8 | SQL | Own idea with `allowSelf` true / false | `ok` / `own_idea` (authorship never returned) |
| T-V9 | SQL | Vote after `idea_vote_close` | `not_open`; totals frozen |
| T-V10 | SQL | 31 calls in one minute | `rate` from call 31 |
| T-V11 | SQL | Empty set `{}` | `ok`; the player's votes cleared |
| T-V12 | SQL | Host removes an idea that has votes | Idea disappears from results; voters' `left` restored on their next call; no stale counts in any view |
| T-V13 | SQL | Unknown or expired token | `unknown_player` |
| T-V14 | SQL | Paused room | `not_open` |

## Database: commands, views and privacy (M2)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-P1 | SQL | Screen token used for `idea_vote_open`, `idea_vote_close`, `idea_spotlight`, `pp_idea_export`, `pp_idea_vote` | All refused |
| T-P2 | SQL | Player token for host commands or export | Refused (`not host`) |
| T-P3 | SQL | Text scan of host, screen, public and other players' `my_state` JSON during voting | No player id, nickname or per-player vote anywhere; only own votes in own `my_state` |
| T-P4 | SQL | `showLive` false, vote open | No `results` in any view; host sees `voters` and `dotsCast` only |
| T-P5 | SQL | `showLive` true | `results` present while voting is open |
| T-P6 | SQL | 2 voters (small room), closed | `small` true; no `votes` numbers in host, screen or export; ranks only |
| T-P7 | SQL | Ties | Competition ranks (1, 2, 2, 4); stable order |
| T-P8 | SQL | Spotlight a pending or removed idea | Refused; spotlight unchanged |
| T-P9 | SQL | `anon` direct access to `pp.idea_votes` and the `pp.` functions | Permission denied (grants test) |
| T-P10 | SQL | Export by host | Shown ideas only; rank, text, votes; no ids, names, flags or timestamps |

## Retention and cleanup (M2)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-R1 | SQL | End the room | `idea_votes` and `open_answers` for the room are 0; the summary has `{n, voters, dots}` and no text |
| T-R2 | SQL | `forget_me` by a voter | Their votes are gone; totals drop accordingly |
| T-R3 | SQL | Expired, idle room: `pp.cleanup(true)` then `pp.cleanup(false)` (test database only) | The dry run counts `idea_votes` and deletes nothing; the real run deletes child-first; a second run finds nothing; active rooms are kept |
| T-R4 | SQL | Run log | Counts only; no text |
| T-R5 | SQL + VT | Cleanup schedule safety test still passes | Only `pp.cleanup(true)` is scheduled anywhere |

## Regression (M2 onwards)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-G1 | SQL | Existing suites: live engine, open answers (79), locale (23), state combined, scoring v2, question banks, grants, cleanup | All pass unchanged |
| T-G2 | E2E | Existing browser suites (including open_answer, 72 checks) | All pass |
| T-G3 | PROD | Existing games (Who is in Control?, Would You Rather?, pilot v2) after each deploy | Run normally; summaries unchanged in form |

## Client logic (M1, M3, M5)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-U1 | VT | `checkVotes` | Same results as T-V2 to T-V8 (shared fixture with the SQL test) |
| T-U2 | VT | `rankIdeas` | Competition ranks; stable order |
| T-U3 | VT | `toCsv` with commas, quotes, newlines, Arabic, `=SUM(1)`, `+cmd`, `@x` | RFC 4180 quoting, BOM, no formula execution (leading `'`) |
| T-U4 | VT | `toMarkdown` with pipes and Arabic | Pipes escaped; table renders |
| T-U5 | VT | Export JSON with `small` true | No vote numbers in either file |

## Browser end-to-end (M3 to M5)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-E1 | E2E | 6 phones, host, projector: collect → approve → open voting → vote → close → results → spotlight → export → End | Every step visible on the right screen; export files downloaded and parsed |
| T-E2 | E2E | Phone reconnect (reload) during voting | Votes and dots left restored; no double counting |
| T-E3 | E2E | Hidden-until-close | No counts on phones or projector until close |
| T-E4 | E2E | Arabic and English ideas | RTL rendering; correct ranking |
| T-E5 | E2E | Firefox and WebKit | Phone vote flow passes (cross-browser job) |
| T-E6 | E2E | Keyboard-only host | Open, close, spotlight and export reachable by keyboard |
| T-E7 | E2E | Creator editor | Add an Ideas question with defaults, publish, practice with simulated voters |

## Production acceptance (M6)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-A1 | PROD | Disposable private game; 8 simulated participants, Arabic and English | Full flow as T-E1; all refusals as specified |
| T-A2 | PROD | Load: 200 simulated voters, 3 changes each in 60 s | p95 under 500 ms for `pp_idea_vote` and `pp_screen_state`; no 5xx |
| T-A3 | PROD | End and retention | 0 votes and ideas left; summary counts only |
| T-A4 | PROD | Health check the next morning | No new FLAG caused by the test (or explained) |

## Real devices (M7)

| ID | Suite | Case | Expected |
|---|---|---|---|
| T-D1 | DEV | iPhone Safari and Android Chrome: submit idea, vote, change votes, lock or reload, see results | Pass on both, with evidence (device sheet extended with these steps) |
| T-D2 | DEV | Desktop host and full-screen projector | Open and close voting, spotlight, export; projector in sync |
