# Stage 1 core tests: results

Branch `claude/phase2-tests`. Written by the cloud session. No Swift compiler here, so everything below was checked by GitHub Actions (`.github/workflows/tests.yml`, macOS 26, iPhone simulator).

## What exists
- Target `VoiceCoachTests` in `project.yml` (unit tests hosted in the app, `@testable import VoiceCoach`), in the VoiceCoach scheme's Test action. The app target is unchanged.
- 83 tests in `VoiceCoachTests/`:
  - **Scoring**, 13 tests (`ScoringTests`): silence, silence plus made-up words, hiss, loud white noise plus stray words, fan hum, steady hum plus stray words, humming with and without words, music plus stray words, a half-second take. None may get a score. Also: too few words gives "few words", the same sound always gives the same result, and a check that Apple's sound classifier runs in the simulator (it does).
  - **Achievements**, 39 tests (`AchievementTests` 34, `TrophyAchievementTests` 5): Um Avalanche, The Statue, Auctioneer, Whisper Mode, Starburst, Robot Mode, Plot Twist, Late Rehearsal, Method Actor, Survived the Nightmare, Bored Hostilia, Silence the Chihuahua. Each has a take that unlocks it and one that must not. Also: when a take counts as finished, Redemption Arc, achievements announced only once, Shame and Won Over cards.
  - **Room director**, 15 tests (`RoomDirectorTests`), using the real cast list `room.json`. Villain counts match 45/35/10/5/3/2 % (10,000 draws and 10,000 cast rooms, ±2.5 points). Young and old versions are never in one room (10,000 friendly plus 10,000 hostile rooms). Every room has 12 different people. Friendly rooms have no villains and every role. Villains wait before the take. The director never asks for a clip a person doesn't have. Reset between takes.
  - **Saving**, 16 tests (`HistorySavingTests` 11, `TrophySavingTests` 5): history and trophies survive a relaunch. Old-format takes still load. One damaged take doesn't hide the others and the file is backed up. A corrupt file is backed up before the next save. Takes are put in date order. The first take and the latest 30 keep their audio. Card numbers never repeat. A removed card stays removed. Trophy state from before Won Over cards still loads.

## Known bugs, recorded as expected failures (`XCTExpectFailure`)
These stay "green" while the bug is there. Once a bug is fixed, its test turns red and the `XCTExpectFailure` must be removed.
- **C4** Silence the Chihuahua unlocks while he barks, and while he stares.
- **B1** Bored Hostilia can never be earned: there is no "bored" clip for her in room.json.
- **B2** Room mood carries over from a dropped take (a report after the reset still counts 12 bored faces).
- **B2** The latecomer's entrance is not reset between takes.
- **C1** A trophy state that fails to decode (a card from a newer build) wipes every trophy, card and card number on the next take.
- **C2** After a clock change, the wrong take's audio is picked for deletion.
- **C3** (plausible) One NaN in a take blocks every later history save.
- **A5** (plausible on a phone) An unreadable history file is treated as empty and then overwritten with no copy. Simulated by removing read permission from the file.
- **C6** Redemption Arc forgets older cards after the first new card.

## CI
- Run `52367497824` (commit `b928086`): unit tests **passed**: 83 tests, 0 unexpected failures, the 10 expected failures above. The job ran in about 10 minutes, and the scoring tests take about 3 of those. The same build also confirms that the app compiles with the ShameCards fix. The separate Compile check run `52359957417` never got a machine.
- **Final run `52370201889` (commit `40120a0`, attempt 4): green.** The unit tests passed (83, 0 unexpected failures, the 10 expected failures listed above). The score-noise step passed too: hiss, fan hum, humming (both cases), music and singing all printed "no score". (Attempts 1 to 3 never got a macOS machine: "not acquired by Runner … capacity constraints". To use only one machine, the harness now runs in the same job as the unit tests.)
- The harness also reported **2 unexpected results on speech**. The step does not fail on these, but they are worth a look by the Mac session:
  - "speech, some room noise" scored 85, but with the noisy-room note, where the harness expected no note.
  - "speech, loud room noise" got **no score** (`cantFollowVoice`), where the harness expected a score with the note.

  Either the harness's expectations are out of date or noise tolerance got worse. Not settled.
- Other speech scores from that run: plain speech 93, with fan 88, faint far voice 75, slow 100 (measured at 160 wpm), fast 65 (255 wpm, pace 0), three dramatic pauses 95.

## Not tested, and why
- **Real speech gets sensible scores in the right order** (normal, slow, fast, pauses): this needs real speech, so it lives only in the score-noise step (Mac `say`). Generated tones can't stand in for it.
- **Rogues' Gallery, Full House, and C7** (Redemption Arc given by a villain who cracked and then shamed you again): these depend on `RoomLibrary.people`, which needs the video clips. The clips are not on GitHub, so the list is empty in CI. They need a run on the Mac with the clips.
- **B3** (a missing clip counted as played): the test checks that every bundled cast member's reactions have clips. In CI it checks nothing (no clips). On the Mac it is a real check.
- **A6** (adding a required field silently erases old take data) is latent, and there is no newer format to test against. **C15** (history and trophies saved separately) needs the result screen flow (Stage 2/3).
- **A1, A2, A3, A3b, A4, A12** (recorder, recogniser, interruptions) need a microphone and a recogniser: Stage 2 (fake mic) or a real phone.
- **The clock set back or forward for streaks (C12)** was not covered in this stage.
