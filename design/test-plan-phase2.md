# Phase 2: automatic testing for Stage Fright (plan, 2026-12-28 — not started)

Goal: bots that actually run the app, over and over, like the RAGE team does — not just people reading code.
Based on `design/rage-team-notes.md`. Phase 1 (reading review) is in `design/review-build36/`.

## Before anything: the build must compile on GitHub
`VoiceCoach/Trophies/ShameCards.swift:310` fails on GitHub's macOS machines (one-line fix in `design/review-build36/VERIFIED.md`). Until the "Compile check" workflow is green, no automatic test can run.

## Stage 1 — Core tests (fast, no screens)
A unit-test target that runs the app's own logic in seconds on every push:
- **Scoring:** the existing Mac harness (`tools/score-noise`) becomes real tests: hiss, hum, music, singing → "no score"; normal, slow, fast, paused speech → sensible scores in the right order.
- **Achievements:** each of the 16+ achievements gets made-up history that should unlock it, and history that must not (e.g. Chihuahua barked → no "Silence the Chihuahua").
- **The Room director:** 10,000 random rooms → villain counts match 45/35/10/5/3/2 %; young/old versions of a person never together; mood and latecomer reset between takes; missing clips not counted as played.
- **Saving:** old-format, half-written and corrupt files → nothing silently wiped; trophies and history survive; card numbers never repeat; clock set back/forward keeps the right recordings.

## Stage 2 — A test mode inside the app (small, test-only switches)
Launch switches (the app already has some, e.g. `-exportCards`, `-demoTrophies`) so bots can put it in any state without tapping through ten screens:
- `-uiTest` fresh, made-up data; `-seedHistory N` N past takes.
- **Fake microphone:** `-fakeMic <file>` feeds a recorded voice through the same path as the real microphone (stumbling, ums, silence, 3-minute speech with pauses).
- **Fake words:** the simulator's speech recogniser is unreliable, so `-fakeTranscript <file>` supplies words with timings. The real recogniser stays a real-phone check.
- `-roomSeed N` repeatable Room; `-villains N` force a number of villains; `-interruptAt S` pretend a phone call at S seconds.
- Room clips are not on GitHub (public repo), so tests use tiny placeholder clips with the same names. The faces themselves stay a real-phone check.
All switches are compiled only into test/debug builds — never in the App Store build.

## Stage 3 — The scripted player (UI tests)
A bot that uses the app like a person, start to finish:
1. First launch → pick a famous speech → record → results (scores at top) → card.
2. Hostile Room with 1–6 villains → villains react to ums/pauses → win one over → Won Over card.
3. Own speech: paste text → 3-minute take → marked-up script → tap a mark to hear it → learn by heart → hit your time → progress screen.
4. Achievements earned by the right takes (Um Avalanche, The Statue, Auctioneer, Plot Twist, Method Actor…).
5. Break it on purpose: interruption mid-take and just after Stop, microphone refused, app sent to background, storage nearly full.
Each flow runs with different random seeds: 3 runs on every push, 20+ in a longer nightly run. Every failure is saved with the exact seed so it can be repeated.

## Stage 4 — The monkey
Random taps and swipes for several minutes per device, then: can the user still get back to the Stage and record? Proven to work by putting one known old bug back in and checking the monkey finds it.

## Stage 5 — Screenshots in three sizes
Every screen on a small iPhone, a large iPhone and an iPad, plus largest text size and dark mode. Saved with each run; a person (or the cloud session, looking at them) checks for cut-off text, overlaps and broken layouts.

## How it runs
GitHub's macOS machines (free for public repositories): compile → core tests (seconds; the rest waits for them) → UI tests on 3 devices → screenshots. On every push to `wip/stage-fright` and on demand; long runs nightly. Notes-only commits use `[skip ci]`. The owner hears only a plain-English summary, and only when something breaks.

## Who does what
- The cloud session writes the tests, test switches and workflow on its own branch (`claude/phase2-tests`), and gets them green on GitHub.
- The Mac session reviews them (independent review), runs them once on the Mac, and merges them into its work.
- Each bug found: smallest way to repeat it → fix (Mac session) → a test that fails without the fix.

## What bots can't check (owner, on a real phone, 3 questions max)
1. A 3-minute own speech with pauses — are all the words in the marked-up script?
2. Take a phone call mid-take — is the take kept?
3. Phone set to UK/Australian English — does it still score?
Plus: how it feels, real sound, the real Room faces.

## Order
Fix compile error → Stage 1 → Stage 2 → Stage 3 → Stage 5 → Stage 4. Stages 1–2 are worth doing even if we stop there.
