# PulsePlay Idea Voting: product and technical concept

Status: **concept for review, not implemented.** Prepared 28 Nov 2026, after the Open Answer release. Nothing here is built until Hussam approves a scope.

**In one paragraph.** Idea Voting lets a room collect ideas, show them, group duplicates, vote anonymously and leave with a ranked, exportable list. It is a reusable platform capability, like Open Answer, which it builds on: ideas *are* open answers, so collection, moderation, anonymity, the projector, retention and cleanup are already built and tested. The new parts are anonymous voting, grouping, a ranked display and a host-only export. Suggested first release: collect, moderate, display, dot-vote, rank, export (roughly the size of the Open Answer release: one migration, one new RPC, three host commands and three views, plus tests). Grouping comes second, AI-assisted clustering only later and only as an opt-in.

## 1. Who it is for

- Team retros and strategy days ("What should we stop doing?", "Top priorities for Q1").
- Workshops with partners and communities (NGO programme design, employer days, bootcamp feedback).
- Classrooms and training cohorts (choose a project topic, questions for a guest speaker).

What makes it PulsePlay rather than a generic tool: phone-first, anonymous by design, Arabic/English in the same room, a projector view that is safe to show, and nothing kept after the session except counts.

## 2. The flow

| Step | Participant (phone) | Host (desktop) | Projector |
|---|---|---|---|
| **Collect** | Types 1 to 3 ideas (same limits and edit window as Open Answer) | Sees ideas arrive anonymously; can close collection | Live count, or ideas as cards (host's choice) |
| **Moderate** | Nothing new | Approves or removes; flagged words and code-like text always wait (existing rules) | Only approved ideas |
| **Display** | Sees the approved ideas | Can clear or reveal (existing) | Wall or list (existing) |
| **Group** (release 2) | Waits | Merges duplicates into one group, renames a group, undoes a merge. Identical wording is pre-grouped by the existing grouping key | Groups shown as one card with "×n" |
| **Vote** | Gets N dots (default 3, max 2 per idea), taps ideas, can change until voting closes | Opens and closes voting; sees how many people voted, not who voted for what | Optional live bars, or hidden until close (default: hidden, to avoid herding) |
| **Discuss** | Sees the ranking | Spotlights one idea at a time; optional timer | Top 3 to 10, spotlighted idea large |
| **Export** | Nothing | Downloads CSV or Markdown (ideas, groups, votes, rank) **before ending the room** | Nothing |

Voting methods, in order of value: **dot voting** (release 1), simple upvote (one per idea; the same engine with N = number of ideas and max 1), ranking (top 3) and impact/effort 2×2 (release 3, only if requested by real users).

## 3. Privacy and fairness rules

- **No one sees who wrote or who voted,** the host included. Only aggregates leave the database. This is the same guarantee as Open Answer.
- **Small rooms:** with fewer than 3 voters, the screen shows ranks without numbers. This reuses the existing `groupMinimum` idea.
- **Own ideas:** voting for your own idea is allowed by default. If the host turns on "no self-voting", the server enforces it without revealing authorship.
- **Herding:** vote counts stay hidden until voting closes, unless the host chooses live bars.
- **Retention:** idea text, groups and votes are deleted with the room (the cascade on End, the expiry purge and the cleanup job, which is extended to count them). The session summary keeps counts only (ideas, voters, votes cast), never text. The only way to keep the ideas is the host's **explicit export** before ending the room.
- **Nothing to an AI provider** in releases 1 and 2. If AI clustering is ever added, it would be opt-in per session, send approved idea texts only (no names, no ids), and say so on the participant screen.

## 4. Technical design (reuse first)

| Concern | Reuse from Open Answer | New |
|---|---|---|
| Activity | `type: 'open'` schema, limits, `display` | New type **`ideas`** with `voting: { dots, maxPerIdea, showLive, allowSelf }`. A separate type keeps `open` unchanged and scoring untouched (never scored) |
| Ideas | `pp.open_answers` (text, key, status, flags), `pp.open_submit`, moderation commands, `_open_view` | nullable `group_id` on `pp.open_answers` (release 2) |
| Groups | — | `pp.idea_groups(id, session_id → sessions on delete cascade, activity_id, title, created_at)` (release 2) |
| Votes | Player tokens, rate limits | `pp.idea_votes(session_id → cascade, player_id → players cascade, answer_id → open_answers cascade, n smallint, primary key (player_id, answer_id))`; RLS on, no policies; access only through definer functions |
| Participant RPC | `pp_my_state` (own ideas) | `pp_idea_vote(p_token, p_activity, p_votes jsonb)`: replaces the player's votes in one call (idempotent, safe on reconnect). Checks: voting open, only shown ideas, total ≤ dots, ≤ max per idea, self-vote rule, rate limit |
| Host commands | `pp_host_command` + `_open_command` pattern | `idea_vote_open`, `idea_vote_close`, `idea_spotlight`; release 2: `idea_group`, `idea_ungroup`, `idea_rename` |
| State | `_state` → `_open_view` | `_idea_view`: per idea or group `votes`, rank, `voters` count, my votes in `my_state`. Never per-player data |
| Projector | `pp.screen_tokens`, `pp_screen_state` (read-only) | Ranking and spotlight views; the screen token can never vote or command (same tests) |
| Export | — | `pp_idea_export(p_code, p_host_token)`: host only, returns approved ideas, groups, vote totals and rank. The file is built in the browser; nothing is stored server-side |
| Summary | `session_summaries.per_activity` counts | `{ ideas, voters, votes }` only |
| Cleanup | `pp.cleanup` | add `idea_votes` and `idea_groups` counts (deleted via cascade and explicitly, child first) |
| Front end | `open.tsx` cards, moderation panel, Arabic RTL, i18n | Dot picker on phones, vote controls and spotlight on host, ranking screen. Arabic and English copy, with German and French in draft |
| Publishing | `schema.ts` (web, `publish`, `draft-questions`) | `IdeasActivity` in all three copies; `KNOWN_ACTIVITY_TYPES` |

**Realtime and load:** voting is bursty, since everyone taps in the same 30 seconds. Votes are one upsert per player per change, debounced 400 ms on the phone, and the screen polls aggregates as Open Answer does. That is fine up to the 500-player cap. Load-test 200 simulated voters before release.

**Locale:** all text rules reuse the Open Answer functions, including the ICU vowel-mark fix (PR #21). CI now runs on ICU like production.

## 5. Tests and acceptance

- SQL: vote limits, idempotent replace, self-vote rule, closed-voting refusal, screen token refused, no per-player data in any view, cascade and cleanup counts, summary counts only. Runs on ICU.
- Vitest: schema, dot logic, ranking ties (shared rank, first-submitted as tie-break only for display order).
- Browser e2e (CI): full flow with 6 simulated phones, host and projector.
- Real devices: the Open Answer device sheet extended with voting steps.

## 6. Release plan

| Release | Scope | Depends on |
|---|---|---|
| **1** | Collect, moderate, display (reused), dot voting, hidden or live results, ranking, spotlight, export, summary counts | Open Answer stable in real sessions; PR #21 applied |
| **2** | Grouping (manual merge, pre-grouping by identical key), group titles | Feedback from release 1 |
| **3** (optional) | Ranking and 2×2 methods; opt-in AI clustering suggestions (host confirms every merge) | Real demand; privacy review |

Each release: feature branch, PR, migration with a rollback script, staging-equivalent checks, approval before the production migration. The same procedure as Open Answer.

## 7. Risks

- **Small groups:** counts can hint at who voted. This is mitigated by hiding numbers below 3 voters and by never showing per-person data.
- **Herding:** mitigated by hidden-until-close as the default.
- **Grouping mistakes** merging ideas that differ: merges are manual, with undo, and the original texts stay visible inside the group.
- **Export leaves PulsePlay:** once downloaded, the file is the host's responsibility. The export screen says so in one line.
- **Scope creep** toward a full workshop tool: keep to the seven steps; no comments or threads.

## 8. Decisions needed from Hussam

1. Separate `ideas` type (recommended) or an option on `open`?
2. Defaults: 3 dots, max 2 per idea, results hidden until close, self-voting allowed?
3. Export formats: CSV and Markdown only, or also a PDF summary?
4. Release 1 without grouping (recommended), or wait for grouping?
5. A first real session to pilot it (which team or partner)?
