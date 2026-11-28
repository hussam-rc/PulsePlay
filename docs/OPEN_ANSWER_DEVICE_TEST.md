# Open Answer: real-device production test (about 25 minutes)

Purpose: confirm on real hardware what the API and CI tests could not. **Record only what was actually done on a real device.** Leave a row blank or write "not tested" otherwise.

**Game:** "TEST – Open Answer acceptance (disposable)" (private, in Hussam's Workspace). It has 1 quiz question, then Cloud (approval, 2 answers, 60 s edit), Wall (shown live, revealed after closing), List (approval, 15 s edit).
**People:** 1 host (desktop), 1 projector (second screen or TV), at least 2 phones: one iPhone (Safari), one Android (Chrome). A third phone helps.
**Network:** phones on mobile data or a different Wi-Fi than the host, at least once.
**Privacy:** use first names or nicknames only. End the room at the end (this deletes all answers).

## Steps

| # | Step | Expected |
|---|---|---|
| 1 | Desktop: Workspace → test game → *Host live*. Click *Projector window*, drag it to the second screen, press *Full screen*. | Projector shows the join code and QR; host keeps all controls. Projector shows no buttons. |
| 2 | Each phone scans the QR, joins with a nickname. One phone uses an Arabic nickname. | Names appear in the host lobby and on the projector lobby. Arabic name is right-to-left. |
| 3 | Quiz question: everyone answers. Host advances. | Correct answer and distribution shown; scoring unaffected by later open questions. |
| 4 | **Cloud**: iPhone types `Calm`, Android types `مُتَحَمِّس`, third phone types `متحمس`. | Each phone shows its own answer with an edit timer. Nothing on the projector until approved. Host sees 3 pending, no names. |
| 5 | Host presses *Show all*. | Cloud on the projector; the two Arabic spellings count as one word (bigger). Mixed Arabic/English renders correctly. |
| 6 | iPhone **edits** `Calm` → `Relaxed` within 60 s. | Host sees the change (pending again); projector updates after approval. |
| 7 | Android submits a second answer, then tries a third. | Second accepted; third refused with a clear message (limit 2). |
| 8 | **Reconnect:** lock the iPhone for 30 s (or switch to another app), then return; then reload the page. | Same question, own answers still listed, no duplicate join, can still edit while the timer runs. |
| 9 | One phone sends a test word that the filter holds (e.g. `sh1t`). | Held for the host (marked), never shown automatically; host presses *Remove*. |
| 10 | Host presses Next (closes the Cloud), then Next to the **Wall**. Phones send ideas in English and Arabic; one sends `<b>hi</b>`. | Wall stays empty during submission (shown after closing). Markup answer is held for the host. |
| 11 | Host presses *Close submissions*, then *Reveal answers* (or key `R` in the host window). | Cards appear; Arabic cards right-aligned; duplicate ideas show "×2". |
| 12 | **List**: phones answer; host approves some, then presses *Clear screen*. | List shows only approved answers; *Clear* empties the projector but the host keeps them. |
| 13 | Projector: leave full screen running 2 minutes, then exit and re-enter full screen. | No freeze, stays in sync with the host (question number, counts). |
| 14 | Host advances to results, then **End**. | Phones show their result (quiz only). After End, phones and projector show the room as ended. |

## Record

| Device | Model and OS version | Browser and version | Role | Steps done | Result / issues | Tester | Date |
|---|---|---|---|---|---|---|---|
| iPhone | | Safari | participant | | | | |
| Android | | Chrome | participant | | | | |
| Desktop (host) | | | host + moderation | | | | |
| Projector screen | | | full-screen projector | | | | |
| Third phone (optional) | | | participant | | | | |

Status on 28 Nov 2026: **no real-device test performed yet.** Done so far: API-level production acceptance with simulated participants, a visual projector check in a desktop browser pane, and the CI browser suite (Chromium; Firefox and WebKit in CI).
