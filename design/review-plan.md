# Stage Fright code review plan (2026-12-28) — not started; owner says when

Built on the RAGE team's notes (`design/rage-team-notes.md`). Code under review: build 36 on `wip/stage-fright` (af38de8 + merge 4389b97).

## Phase 1 — Review (now possible from the cloud, no Mac needed)
- 3 reviewers split by area: (a) recording, audio, scoring, voice print; (b) The Room, villains, reactions, portraits; (c) Library, own speech, cards, achievements, saving/storage, settings.
- Each gets the code and what it is meant to do (from HANDOFF/pending-changes), not our guesses.
- Findings must say how to make the bug happen. A separate checker tries to disprove each one; what can't be shown is labelled "guess".
- "Break it on purpose" list for each reviewer: microphone refused, call interrupts a recording, headphones in/out, screen locks, app killed while saving, storage full, very long/empty speech text, first launch with no data.
- Output: one plain-English list for the owner, most serious first, each with what not checked.

## Phase 2 — Automatic testing (bigger job; owner to approve separately)
- GitHub macOS workflow: unit tests for scoring/analysis logic, then simulator UI tests on a small iPhone, a large iPhone and an iPad.
- Launch switches to jump straight to any screen with made-up data (the app already has one for cards: `-exportCards`).
- Feed a recorded audio file instead of the microphone, so scoring and The Room can be tested without a person.
- Screenshots of every screen in three sizes, and someone looks at them (catches cut-off text).
- Prove the tests work by putting a known old bug back in.

## Not covered by any of this
Feel, real sound, real microphones, heat/battery. One short real-phone test by the owner, with a log to copy and at most three questions.
