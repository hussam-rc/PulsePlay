# Open Answer: real-device acceptance test (about 25 minutes)

Purpose: confirm on real hardware what the API and CI tests could not. **Record only what was actually done on a real device, with evidence.** A step without a result and evidence counts as "not tested". Simulated participants, CI browsers or a desktop browser pretending to be a phone do not count.

Status: **not yet performed** (prepared 28 Nov 2026).

## Session details (fill in when scheduled)

| Item | Value |
|---|---|
| Test date and time (Zurich) | _to be assigned_ |
| Location / call link | _to be assigned_ |
| Host (H) | Hussam |
| Tester A (iPhone, Safari) | _name to be assigned_ |
| Tester B (Android, Chrome) | _name to be assigned_ |
| Projector (P) | _second display, TV or projector, to be confirmed_ |
| Where evidence is stored | _folder or link for the record and screenshots_ |

## Roles and setup

| Role | Who | Device | Needs |
|---|---|---|---|
| **H** Host | Hussam (the game is private to his account) | Desktop or laptop, Chrome/Edge/Safari, signed in to PulsePlay | Can share a second screen |
| **P** Projector | Same computer as H | Second display, TV or projector (full screen) | HDMI/AirPlay, or a second monitor |
| **A** Tester A | Internal tester 1 | **Real iPhone, Safari** | Mobile data available (step 8) |
| **B** Tester B | Internal tester 2 | **Real Android phone, Chrome** | Mobile data available (step 8) |

- **Game:** "TEST – Open Answer acceptance (disposable)" (private, published v1). It has 1 quiz question, then:
  - Cloud: approve, 2 answers, 60 s edit
  - Wall: shown live, revealed after closing
  - List: approve, 15 s edit
- **Before you start (H):**
  1. Open Workspace, find the test game and press *Host live*.
  2. Press *Projector window*, move it to the second display and press *Full screen*.
  3. Have a screenshot tool ready (desktop and phones).
- **Privacy:** testers use a first name or nickname only. Nothing personal goes into answers. H presses *End* at the end, which deletes all answers.
- **Screenshots:** take the ones marked 📸. Name them `<step>-<role>-<device>.png` (for example `05-P-projector.png`) and attach them to the record. Screenshots must not show anyone else's personal data.

## Steps

| # | Who | Step | Expected | 📸 |
|---|---|---|---|---|
| 1 | P | Projector shows the join screen | Join code and QR visible; no host buttons on the projector | 📸 P |
| 2 | A, B | Scan the QR (A with the iPhone camera, B with the Android camera or Chrome), join. A uses a Latin nickname, B an Arabic nickname | Both see the waiting screen; names appear on H and P; the Arabic name reads right-to-left | 📸 A, B |
| 3 | H, A, B | Quiz question: A and B answer, H presses Next | Correct answer and distribution shown on all screens | — |
| 4 | A, B | **Cloud:** A sends `Calm`. B sends `مُتَحَمِّس` (with vowel marks), then a second answer `متحمس` (without marks) | Each phone shows its own answers with an edit timer. P shows nothing yet. H sees 3 pending, no names | 📸 H |
| 5 | H | Press *Show all* | The cloud appears on P; the two Arabic spellings count as **one** word (bigger); Arabic and English render correctly | 📸 P |
| 6 | A | Within 60 s, **edit** `Calm` → `Relaxed` | H sees the edit (pending again); after H shows it, P updates | — |
| 7 | B | Try a third answer | Refused with a clear message (limit 2) | 📸 B |
| 8 | A, B | **Reconnect:** A locks the iPhone 30 s and returns, then reloads. B switches from Wi-Fi to mobile data, then reloads | Same question, own answers still listed, no duplicate join, still able to edit while the timer runs | 📸 A, B |
| 9 | A, B | A sends a word the filter holds, e.g. `sh1t`. B sends `حَقِير` (a blocked Arabic word written with vowel marks) | Both held for H as "Check: may be offensive", never shown automatically. H presses *Remove* on both | 📸 H |
| 10 | H, A, B | H presses Next twice (closes the Cloud, opens the **Wall**). A sends an English idea, B an Arabic idea; A also sends `<b>hi</b>` | The Wall stays empty while submissions are open; `<b>hi</b>` is held as "looks like code" | — |
| 11 | H | Press *Close submissions*, then *Reveal answers* (or key `R` in the host window) | Cards appear on P; Arabic cards right-aligned; duplicates show "×2" if any | 📸 P |
| 12 | H, A, B | **List:** A and B answer; H shows one, then the other, then presses *Clear screen* | The list shows only shown answers; *Clear* empties P but H keeps the answers | 📸 P |
| 13 | P | Leave full screen running 2 minutes; exit and re-enter full screen | No freeze; question number and counts stay in sync with H | — |
| 14 | H, A, B | H advances to results, then presses **End** | Phones show their quiz result. After End, phones and P show that the room has ended | 📸 A, B |

## Record (fill in during the test)

**Devices actually used**

| Role | Make, model | OS version | Browser and version | Network(s) used | Tester |
|---|---|---|---|---|---|
| A | | iOS | Safari | | |
| B | | Android | Chrome | | |
| H | | | | | |
| P | (display type and connection) | | | | |

**Results**

| # | A result | B result | H/P result | Issue (what happened, how often) | Screenshot files |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |
| 4 | | | | | |
| 5 | | | | | |
| 6 | | | | | |
| 7 | | | | | |
| 8 | | | | | |
| 9 | | | | | |
| 10 | | | | | |
| 11 | | | | | |
| 12 | | | | | |
| 13 | | | | | |
| 14 | | | | | |

Result values: **pass**, **fail** (describe), **not tested** (say why).

**Sign-off**

| | |
|---|---|
| Date and time | |
| Room ended (all answers deleted) | yes / no |
| Blocking issues | |
| Non-blocking issues | |
| Gate decision (Idea Voting gate 3) | pass / fail; decided by Hussam |

**Gate rule:**
- The gate passes only when steps 2, 4–9 and 11–14 pass on **both** the real iPhone (Safari) and the real Android phone (Chrome), plus the host and projector steps.
- Any blocking issue must be fixed and the failed steps repeated.
