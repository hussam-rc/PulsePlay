# PulsePlay Idea Voting: implementation specification (release 1)

Status: **specification only, no code.** Implementation starts only after the start gate in [IDEA_VOTING_CONCEPT.md](IDEA_VOTING_CONCEPT.md) section 8 is met. Test cases: [IDEA_VOTING_TEST_CASES.md](IDEA_VOTING_TEST_CASES.md). Pilot: [IDEA_VOTING_PILOT_GUIDE.md](IDEA_VOTING_PILOT_GUIDE.md).

Approved decisions (28 Nov 2026):
- a separate reusable `ideas` activity type, built on the Open Answer infrastructure
- 3 dots per participant, at most 2 per idea
- voting for one's own idea allowed
- results hidden until voting closes
- CSV and Markdown export
- no manual grouping and no AI clustering in release 1

PulsePlay is the only brand; `ideas` is a platform capability usable in any compatible experience.

## 1. Activity schema (M1)

Added to all three schema copies (`web/src/engine/schema.ts`, `supabase/functions/publish/schema.ts`, `supabase/functions/draft-questions/schema.ts`), with a parity test.

```ts
export const IdeasActivity = z.object({
  ...base,
  type: z.literal('ideas'),
  display: z.enum(['wall', 'list']).default('wall'),            // how approved ideas are shown before voting
  maxChars: z.number().int().min(1).max(140).default(80),
  maxResponses: z.number().int().min(1).max(5).default(2),      // ideas per participant
  submitSec: z.number().int().min(0).max(600).default(0),       // 0 = open until the host closes it
  editSec: z.number().int().min(0).max(120).default(30),
  moderation: z.enum(['approve', 'live']).default('approve'),
  placeholder: z.string().max(60).optional(),
  voting: z.object({
    dots: z.number().int().min(1).max(10).default(3),
    maxPerIdea: z.number().int().min(1).max(10).default(2),
    allowSelf: z.boolean().default(true),
    showLive: z.boolean().default(false),                       // false = counts hidden until voting closes
  }).default({}),
});
```

- `Activity` union and `KNOWN_ACTIVITY_TYPES` gain `'ideas'`. `timingOf` treats `ideas` like `open` (`submitSec || 86400`).
- Validation (`validateExperience`):
  - **error** if `voting.maxPerIdea > voting.dots`
  - **warning** for `moderation: 'live'`, with the same text as Open Answer
  - **warning** if `voting.dots > 5` ("long voting rounds")
- Never scored: `scoring.ts`, `_player_stats` and the result bands ignore `ideas`, as they ignore `open` (test T-S5).
- The no-code editor exposes the type only in M5.

## 2. Database (M2)

One additive migration, `YYYYMMDD_pp_idea_voting.sql`, plus `supabase/manual/rollback_YYYYMMDD_idea_voting.sql`. No existing table changes shape; no data migration.

### 2.1 Ideas reuse `pp.open_answers`

- `pp.open_submit`: the type check `a->>'type' <> 'open'` becomes `a->>'type' not in ('open','ideas')`. Everything else is unchanged: cleaning, key, flags (including the Arabic vowel-mark rule), limits, edit window, moderation status.
- `pp._open_command` (approve, remove, close, reveal, clear) and `pp._open_view` work for `ideas` as for `open`. `_state` builds `op` for both types.
- `pp._public_activity` returns the `open` settings block for `ideas` too, plus a `voting` block (`dots`, `maxPerIdea`, `allowSelf`, `showLive`).

### 2.2 New table

```sql
create table pp.idea_votes (
  session_id  uuid not null references pp.sessions(id) on delete cascade,
  player_id   uuid not null references pp.players(id) on delete cascade,
  answer_id   uuid not null references pp.open_answers(id) on delete cascade,
  activity_id text not null,
  n           smallint not null check (n between 1 and 10),
  updated_at  timestamptz not null default now(),
  primary key (player_id, answer_id)
);
create index idea_votes_room on pp.idea_votes (session_id, activity_id);
alter table pp.idea_votes enable row level security;   -- no policies: definer functions only
```

### 2.3 Voting state (no change to the phase machine)

- **Collect** is the existing `answer` phase.
- Closing submissions (`open_close` or Next) moves to `reveal`.
- Voting happens **inside `reveal`**, controlled by `sessions.settings->'ideas'->activity_id`. This is the same pattern as Open Answer's `revealed` and `clearedAt`.

```json
{ "vote": "none" | "open" | "closed", "openedAt": ms, "closedAt": ms, "spotlight": "<answer uuid>" | null }
```

Next from `reveal` advances as today, whatever the vote state.

### 2.4 Participant RPC

`pp.idea_vote(p_token text, p_activity text, p_votes jsonb) returns jsonb`, plus the wrapper `public.pp_idea_vote` (security definer, `search_path = ''`, executable by `anon` and `authenticated` only).

- `p_votes` is the player's **complete** vote set: `{"<answer uuid>": n, ...}` (an empty object clears all votes). The call replaces the stored set in one transaction, so it is idempotent and a reconnect or retry is safe.
- Check order and return `{status}`:

| Status | When |
|---|---|
| `unknown_player` | token not found |
| `rate` | more than 30 calls per player per minute (key `vote:<player_id>`) |
| `not_open` | room not on this `ideas` activity, not in `reveal`, paused, or vote state not `open` |
| `invalid` | malformed JSON, a non-integer or < 1 count, an id that is not a **shown** idea of this activity in this room |
| `too_many` | sum > `dots` |
| `too_many_on_one` | any count > `maxPerIdea` |
| `own_idea` | `allowSelf = false` and an id is the player's own idea |
| `ok` | returns `{status:'ok', used, left}` |

- A removed (hidden) idea's votes are deleted by `idea_vote` on the next call and ignored by every view (`status = 'shown'` join), so removing an idea after votes never shows stale counts.

### 2.5 Host commands (in `pp.host_command`, delegated to `pp._idea_command`)

| Command | Allowed when | Effect |
|---|---|---|
| `idea_vote_open` | `ideas` activity in `reveal`; vote state `none` or `closed` | vote = `open`, `openedAt` |
| `idea_vote_close` | vote = `open` | vote = `closed`, `closedAt` |
| `idea_spotlight` | vote = `closed`; `args.id` is a shown idea or null | sets or clears `spotlight` |

The existing `open_approve`, `open_hide`, `open_reveal` and `open_clear` commands keep working on `ideas`. Screen tokens are refused for every command, which existing code already enforces.

### 2.6 Views

`pp._idea_view(s sessions, a jsonb, p_host boolean)`, merged into `op` as `op.ideas`:

```json
{ "vote": "none|open|closed", "voters": 5, "dotsCast": 14,
  "results": [ { "id": "<uuid>", "votes": 4, "rank": 1 } ],
  "spotlight": "<uuid>|null", "small": false }
```

- `results` is present only when `vote = 'closed'`, or `vote = 'open' and showLive`.
- Ranking uses standard competition ranking (1, 2, 2, 4): ties share a rank, and display order within a tie is the time the idea was shown.
- `small = voters < 3`: phones and projector then show the order but **no numbers**. The host also sees no numbers, so the rule cannot be bypassed by looking at the host screen in a small room.
- Never per-player data: no player id, no "who voted for what", in any view, for host, screen or public.
- `pp.screen_state` passes `op.ideas` through, with items filtered to shown ones as today.
- `pp.my_state` adds `ideaVotes: { "<activity>": { "<answer uuid>": n } }` and `ideaDots: { "<activity>": { used, left } }`, for the calling player only.

### 2.7 Export

`pp.idea_export(p_code text, p_host_token text) returns jsonb` plus the public wrapper; **host token only**. A screen token, player token or anon caller gets `not host`.

```json
{ "title": "...", "activity": { "id": "...", "prompt": "..." }, "exportedAt": ms,
  "ideas": [ { "rank": 1, "text": "...", "votes": 4 } ], "voters": 5, "small": false }
```

- Approved (shown) ideas only. No ids, names, flags, removed ideas or timestamps per idea.
- If `small`, `votes` is omitted and only the rank is returned.
- The CSV and Markdown files are built in the browser (section 4.4); nothing is stored server-side.

### 2.8 Summary, retention, cleanup

- `end`: `per_activity[<ideas id>] = {n: shown ideas, voters, dots}`. **No text.**
- Cascade: `sessions → open_answers → idea_votes`, and `players → idea_votes`. The End command, the expiry purge on room creation and `pp.cleanup` remove everything.
- `pp.cleanup`: adds an `idea_votes` count and an explicit child-first delete before `open_answers`. Production stays report-only; nothing changes in the schedule.
- `pp.forget_me` deletes the caller's votes explicitly (it already cascades via players; the test asserts it).

### 2.9 Grants

| Function | anon | authenticated |
|---|---|---|
| `public.pp_idea_vote`, `public.pp_idea_export` | execute | execute |
| `pp.idea_vote`, `pp.idea_export`, `pp._idea_view`, `pp._idea_command` | none | none |
| table `pp.idea_votes` | none | none |

## 3. Shared client logic (M1/M3, `web/src/engine/ideas.ts`)

Pure functions used by the practice engine, phones, host and tests:
- `checkVotes(votes, voting, shownIds, ownIds)` → `ok`, or the same status codes as the server
- `dotsLeft(votes, voting)`
- `rankIdeas(results)` → competition ranks (1, 2, 2, 4) with a stable display order
- `toCsv(exportJson)` and `toMarkdown(exportJson)`: RFC 4180 quoting, UTF-8 with BOM for Excel, Arabic kept as is, newlines in text replaced with spaces, and formula prefixes (`= + - @`) neutralised with a leading `'` (CSV injection)

## 4. Front end

### 4.1 Phone (M3)
- **Collect:** reuses the Open Answer input (limit, edit timer, own answers list).
- **Vote:** a list of shown ideas, each with `–` and `+` dot controls and a "3 dots left" header; no counts while hidden; a clear "Voting closed" state.
- Votes are sent as the full set, debounced 400 ms. On reconnect, they are restored from `my_state.ideaVotes`.
- RTL and Arabic-friendly: each idea text is rendered with `dir="auto"`.
- Accessibility: buttons at least 44 px; screen-reader labels ("Add a dot to: …").

### 4.2 Host (M4)
- The moderation panel is reused for the collect phase.
- After closing submissions: *Open voting*, then "x of y people voted" with no numbers per idea unless live, then *Close voting*.
- Results: ranked list with counts (or ranks only if `small`), *Spotlight* per idea, *Clear spotlight*, *Export CSV* / *Export Markdown*.

### 4.3 Projector (M4)
- **Collect:** reuses the wall or list.
- **Vote:** "Voting open: x people have voted", with no counts.
- **Closed:** top 10 ranked bars, numbers hidden when `small`; a spotlighted idea is shown large.
- Polling as today; no new realtime channel.

### 4.4 Export (M5)
- The *Export* buttons call `pp_idea_export` and download `pulseplay-ideas-<date>.csv` / `.md`.
- One line above the buttons: "This file contains the ideas and is yours to keep safe; ending the room deletes them from PulsePlay."
- Available until the host presses End; the End confirm dialog reminds the host to export first.

### 4.5 Creator editor and practice (M5)
- New "Ideas" question in the no-code editor with the approved defaults.
- Practice mode simulates 5 to 8 voters locally (no server).

## 5. Copy (English, then Arabic)

- Arabic strings are needed for every key; they need native review before the pilot.
- German and French stay in draft.
- Key strings: "Add your idea", "Vote for the best ideas", "{n} dots left", "You can put up to {m} dots on one idea", "Voting closed", "Results", "Open voting", "Close voting", "Spotlight", "Export CSV", "Export Markdown", "{x} of {y} people voted".

## 6. Performance targets (checked in M6)

- 200 simulated voters, each changing votes 3 times within 60 s: server p95 under 500 ms for `pp_idea_vote` and `pp_screen_state`; 0 errors other than deliberate refusals.
- Projector shows final results within 3 s of *Close voting*.

## 7. Rollback

| Layer | Rollback |
|---|---|
| Frontend | Revert the build PR |
| Edge Functions | Redeploy the previous `schema.ts` (an experience that already contains `ideas` then fails validation on re-publish, but existing published versions keep working) |
| Database | `rollback_YYYYMMDD_idea_voting.sql` restores `open_submit`, `_state`, `host_command`, `my_state`, `_public_activity`, `screen_state` and `cleanup` to their previous definitions, and drops the new functions. `pp.idea_votes` is **kept** (and emptied by normal retention); a separate approval-only purge script drops it |
