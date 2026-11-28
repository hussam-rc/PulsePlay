# PulsePlay Idea Voting: concept and implementation plan

Status: **concept approved by Hussam on 28 Nov 2026, with the decisions in section 1. Not implemented.** Coding starts only when the start gate in section 8 is met.

**In one paragraph.** Idea Voting lets a room collect ideas, show them, vote on them anonymously with dots, and leave with a ranked, exportable list. It is a reusable PulsePlay platform capability: a new activity type, **`ideas`**, that any compatible experience can include, alongside quiz, poll, scale, reflection and open questions. It is not tied to any single game. Ideas reuse the Open Answer engine, so collection, moderation, anonymity, the projector, retention and cleanup are already built and tested. Release 1 adds dot voting, a ranked display, a spotlight and a host-only export. Manual grouping is release 2. There is no AI clustering in release 1.

## 1. Decisions (28 Nov 2026)

| # | Decision |
|---|---|
| 1 | A separate **`ideas`** activity type that reuses Open Answer infrastructure (tables, submission, moderation, projector, retention). `open` stays unchanged |
| 2 | Defaults: **3 dots** per participant, **max 2 per idea**, voting for one's own idea **allowed**, results **hidden until voting closes** |
| 3 | Export **CSV and Markdown** in release 1. PDF summaries come later |
| 4 | Release 1 **without manual grouping**. Grouping is release 2 |
| 5 | First pilot: an **internal Remotecoders team workshop** (section 9) |
| — | Anonymous voting and all existing privacy safeguards stay. Existing moderation and projector infrastructure is reused. **No AI clustering in release 1** |
| — | PulsePlay is the only product brand. The feature is generic and organised as a platform capability, not around one game |

## 2. Who it is for

- Team retros and strategy days ("What should we stop doing?", "Top priorities for Q1").
- Workshops with partners and communities (programme design, employer days, cohort feedback).
- Classrooms and training cohorts (choose a project topic, questions for a guest speaker).

What makes it PulsePlay: phone-first, anonymous by design, Arabic and English in the same room, a projector view that is safe to show, and nothing kept after the session except counts.

## 3. The flow (release 1)

| Step | Participant (phone) | Host (desktop) | Projector |
|---|---|---|---|
| **Collect** | Types up to N ideas (default 2; same text limits and edit window as Open Answer) | Sees ideas arrive anonymously; closes collection | Count of ideas received, or approved ideas as cards (host's choice) |
| **Moderate** | — | Approves or removes; flagged words and code-like text always wait (existing rules, including the Arabic vowel-mark fix) | Approved ideas only |
| **Display** | Sees the approved ideas | Can clear or reveal (existing) | Wall or list (existing) |
| **Vote** | Gets 3 dots and taps ideas (max 2 per idea); can change votes until voting closes; sees dots left | Opens and closes voting; sees "x of y people voted", never who voted for what | "Voting open" and the number of voters; **no counts until voting closes** (the host can switch to live bars per question) |
| **Discuss** | Sees the ranking | Spotlights one idea at a time; optional timer | Ranked top 3 to 10; spotlighted idea large |
| **Export** | — | Downloads CSV or Markdown (ideas, vote totals, rank) **before ending the room** | — |
| *Group (release 2)* | — | Merges duplicates, names groups, undoes merges; identical wording pre-grouped by the existing key | Groups as one card with "×n" |

Voting methods: **dot voting** in release 1. A simple upvote is the same engine with max 1 per idea and dots = number of ideas, offered as a setting. Ranking and impact/effort 2×2 come later, only if real users ask for them.

## 4. Privacy and fairness rules

- **No one sees who wrote or who voted,** the host included. Only aggregates leave the database. This is the same guarantee as Open Answer.
- **Small rooms:** with fewer than 3 voters, the screen and phones show the order without numbers (reuses the idea of `privacy.groupMinimum`).
- **Own ideas:** voting for your own idea is allowed by default. A host setting "no self-voting" is enforced by the server without revealing authorship.
- **Herding:** counts are hidden until voting closes, by default.
- **Retention:** idea text and votes are deleted with the room: End command, expiry purge on room creation, and the cleanup job, which counts them; deletion stays report-only until approved. The session summary keeps counts only (ideas, voters, dots cast), never text. The only way to keep ideas is the host's explicit export before End, and the export screen says the file is then the host's responsibility.
- **AI:** none in release 1 or 2.

## 5. Technical design (reuse first)

| Concern | Reuse | New |
|---|---|---|
| Activity schema | `OpenActivity` fields (`maxChars`, `maxResponses`, `editSec`, `moderation`, `display`, `placeholder`) | `IdeasActivity` (`type: 'ideas'`) with `voting: { dots: 3, maxPerIdea: 2, allowSelf: true, showLive: false }`; in all three schema copies (web, `publish`, `draft-questions`); `KNOWN_ACTIVITY_TYPES`. Never scored |
| Ideas | `pp.open_answers`, `pp.open_submit`, `_open_command` (approve, remove, close, reveal, clear), flag and markup rules | `open_submit` accepts `type in ('open','ideas')` |
| Votes | Player tokens, `_rate` | `pp.idea_votes(session_id → sessions cascade, player_id → players cascade, answer_id → open_answers cascade, activity_id, n smallint check (n between 1 and 10), primary key (player_id, answer_id))`. RLS on, no policies, definer functions only |
| Participant RPC | `pp_my_state` (own ideas) | `pp_idea_vote(p_token, p_activity, p_votes jsonb)`: replaces the player's votes in one call (idempotent, safe on reconnect). Checks: voting open, ideas shown and in this activity, total ≤ dots, ≤ max per idea, self-vote rule, rate limit. `my_state` adds own votes and dots left |
| Host commands | `pp_host_command` dispatch | `idea_vote_open`, `idea_vote_close`, `idea_spotlight` (stored in `sessions.settings`, like the Open Answer reveal and clear state) |
| State | `_state` → `_open_view` | `_idea_view`: per idea `votes` and `rank` (only when closed or live), `voters`, `phase` (collect, vote, results), spotlight id. No per-player data in any view |
| Projector | `pp.screen_tokens`, `pp_screen_state` (read-only) | Ranking and spotlight; screen tokens can never vote or command |
| Export | — | `pp_idea_export(p_code, p_host_token)`: host only; returns approved ideas, totals and rank. CSV and Markdown are built in the browser; nothing is stored |
| Summary | `session_summaries.per_activity` | `{ n, voters, dots }` only |
| Cleanup | `pp.cleanup` (report-only in production) | add `idea_votes` count and child-first delete |
| Front end | `open.tsx` cards, moderation panel, RTL, i18n | Dot picker (phone), vote controls, voter count and spotlight (host), ranking screen; English and Arabic copy (Arabic needs native review), German and French in draft |
| Practice mode | Practice engine for `open` | Local dot voting with simulated votes, so creators can preview |

**Load:** voting is bursty. Each player change is one upsert of the whole vote set, debounced 400 ms on the phone, and screens poll aggregates as Open Answer does. Load-test 200 simulated voters before release.

**Locale:** all text rules reuse the Open Answer functions. CI runs on ICU, as production does.

## 6. Implementation plan: independently testable milestones

Each milestone is its own feature branch and PR, small enough to review alone. Everything is additive, so the database is never ahead of the frontend in a way that breaks existing games. `ideas` stays invisible to creators until M5.

| # | Milestone | Done when (tests) | Production impact |
|---|---|---|---|
| **M0** | Start gate check and pilot brief | Section 8 gate met; pilot date and facilitator agreed | None |
| **M1** | Schema: `IdeasActivity` in the three schema copies, validation warnings, practice-engine stub | Vitest: valid and invalid configs, defaults, parity of the three copies; existing tests green | `publish` and `draft-questions` redeploy (they accept the type; no creator UI yet) |
| **M2** | Database: `idea_votes`, `pp_idea_vote`, host commands, `_idea_view`, `my_state` additions, summary counts, cleanup counts, rollback script | SQL suite on ICU: limits, idempotent replace, own-vote rule, refused when closed, screen token refused, no per-player data in any view (text scan), cascade, cleanup dry and real runs, summary counts only; `state_combined` and live-engine suites still pass | One additive migration (with approval); existing games unaffected |
| **M3** | Participant phone UI: collect (reused), dot picker, dots left, change votes, reconnect | Vitest on view logic; Playwright with 6 phones (Chromium in CI, Firefox and WebKit in the cross-browser job): reconnect keeps votes | Frontend build PR |
| **M4** | Host and projector: open and close voting, voter count, hidden-until-close, ranking, spotlight, small-room rule | Playwright: host + projector + phones; screenshot review; keyboard shortcuts | Frontend build PR |
| **M5** | Export and creator editor: CSV and Markdown export, `ideas` in the no-code editor with defaults, practice mode | Vitest: CSV escaping (commas, quotes, Arabic, newlines), Markdown table; export contains no names or ids; editor round-trip | Frontend build PR; feature visible to creators |
| **M6** | Production acceptance with simulated participants, load test (200 voters), privacy review | Acceptance checklist like Open Answer Phase C; server p95 under 500 ms at 200 voters | None (disposable private game) |
| **M7** | Real-device test (device sheet extended with voting steps), then the internal pilot | Device table filled with real devices; pilot debrief | None |

Rollback per milestone:
- Frontend: revert the build PR.
- Database: `supabase/manual/rollback_<date>_idea_voting.sql` drops the new functions and restores the previous ones.
- Vote rows are left to normal retention; a rollback never deletes them.

## 7. Risks

| Risk | Mitigation |
|---|---|
| Small groups: counts hint at who voted | Numbers hidden below 3 voters; never per-person data |
| Herding | Hidden until close by default |
| Burst load when voting opens | Debounced whole-set upsert; load test in M6 |
| Export leaves PulsePlay | Host-only, explicit, warned; no server copy |
| Scope creep toward a workshop suite | Seven steps only; no comments, threads or participant accounts |
| Grouping requests in the pilot | Collected as feedback for release 2; duplicates stay visible and voters can split their dots |

## 8. Start gate (no coding before this)

1. Arabic moderation fix (PR #21) merged, migration `pp_open_flag_marks` applied, and the frontend deployed and verified in production.
2. Open Answer production stability: the daily health check has run for at least 7 days with no CRITICAL result, and every FLAG is explained.
3. Real-device test of Open Answer done on at least iPhone Safari and Android Chrome (device sheet filled with real devices), and any blocking issue fixed.
4. Hussam confirms the milestone plan and the pilot.

## 9. First pilot: internal Remotecoders team workshop

- **Group:** one Remotecoders team (about 8 to 20 people, Bern and Cairo, mixed Arabic and English), with a facilitator who has hosted a PulsePlay game before.
- **Format:** 30 minutes, on a projector or a shared screen in a video call. Example question: "What is one thing that would make our week easier?"
  - Collect: 6 min
  - Moderate: 3 min
  - Vote: 5 min
  - Discuss the top 3: 15 min
  - Then export
- **Settings:** defaults (3 dots, max 2, own votes allowed, hidden until close); moderation "approve".
- **Measures (aggregate only):**
  - ideas per person
  - share of people who voted
  - time to vote
  - submission or vote errors (from the health check)
  - facilitator and participant feedback (3 questions after the session)
  - whether the export was usable as meeting notes
- **Success:**
  - at least 80 % of participants vote
  - no blocking issue
  - the facilitator would use it again
  - any demand for grouping is noted for release 2
- **Data:** the export belongs to the team; the room is ended at the end of the session.
