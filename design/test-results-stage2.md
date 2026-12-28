# Stage 2 test mode: results

Branch `claude/phase2-tests`. Written by the cloud session. There is no Swift compiler here, so GitHub Actions did all the checking.

## What it is
Launch switches that put a **debug build** into a known state, for the Stage 3 scripted player (XCUITest `app.launchArguments`) and for the unit tests. All the switch code is in one file, `VoiceCoach/Chassis/TestHooks.swift`, inside `#if DEBUG`. The production code gets small hook points only. The App Store (Release) build has none of it, and the compile check now proves that (see CI below).

## The switches
| Switch | What it does |
|---|---|
| `-uiTest` | A fresh, separate save folder (`Application Support/UITest`, wiped at launch) and a separate settings suite (`VoiceCoachUITest`). Real takes and settings are never touched. Animations off. Onboarding skipped (add `-uiTestOnboarding` to see it). Placeholder Room clips on. |
| `-seedHistory <name>` | Needs `-uiTest`, so real takes are safe. Preloads a history: `empty`, `few` (3 takes), `many` (35, past the 30 takes that keep audio), `old` (3 takes in the format from before prints were kept), or a number (`12`). One take a day, the last one yesterday, fixed made-up scores, no audio files. |
| `-fakeMic <name>` | Plays a sound file into the recorder in real time instead of the microphone. It goes through the same steps as real microphone buffers: the level meter, the take's samples, and the speech recogniser's request. No microphone permission prompt and no audio session. Names: `speech-clear`, `speech-ums`, `speech-pauses` (bundled, about 20 s each), `silence`, or a file path. After the file ends it plays silence. Add `-fakeMicLoop` to play the file again and again instead (for 3-minute takes). |
| `-fakeTranscript <name or text>` | Replaces the speech recogniser with fixed words and times. Each word is handed over once the take reaches it, so The Room's live reactions see them too. Give it a fixture name (`speech-ums` matches `-fakeMic speech-ums`), a JSON file path, or plain text (one word every 0.4 s from 0.6 s). No speech permission prompt. `-fakeTranscriptDelay <s>` makes the fake recogniser take that long after Stop. |
| `-roomSeed <n>` | The Room's random choices (who sits where, their moods, clip offsets, reactions, chat) come from a repeatable generator. The same seed always casts the same room. Reactions also depend on timing, so a whole take is only roughly repeatable. |
| `-villains <n or ids>` | A hostile room gets exactly n villains (0 to 6), or exactly the named ones: `-villains hostilia,villain-12`. With names, the "young and old version never together" rule is not checked. |
| `-interruptAt <s>` | That many seconds into each take, the app gets the system's "audio interrupted" notice, as a phone call or Siri would send it. This also works after Stop, while the words are still coming (with `-fakeTranscriptDelay`). |
| `-placeholderRoom` | Comes on with `-uiTest`. When a Room clip isn't in the build (as on GitHub), a 5-second solid-colour video stands in for it: grey for ordinary people, dark red for villains. No faces. So The Room runs on CI. |

Example for Stage 3: `-uiTest -seedHistory few -fakeMic speech-ums -fakeTranscript speech-ums -roomSeed 7 -villains 2`.

**Accessibility identifiers** (debug builds only, invisible): `record.start`, `record.stop` (the round button), `audience.menu` (pick Friendly or Hostile room there), `screen.stage`, `screen.check` (the take sheet), `screen.result`, `screen.library`, `screen.trophies`, `room.wall`. The tabs can be tapped by their labels (STAGE, LIBRARY, GALLERY, PRACTICE).

**Fixtures** are in `VoiceCoach/TestFixtures` (about 0.4 MB). They are made by `scripts/make_test_fixtures.py`: a made-up espeak-ng voice (no real person) and solid-colour clips made with ffmpeg. They are bundled in debug builds only (`EXCLUDED_SOURCE_FILE_NAMES` in Release).

## What the unit tests show (`VoiceCoachTests/TestHooksTests.swift`, 19 tests)
- Every switch is read, bad or missing values are ignored, and the test app itself starts with no switches.
- **Deterministic score:** each fake take plus its words gets the same Voice Score every time through the app's real scoring (sound classifier included): speech-clear **79**, speech-ums **56** (Fillers 0, 10 ums), speech-pauses **86** (longest pause over 2 s). These totals are now pinned.
- A whole take with `-fakeMic` + `-fakeTranscript` through the real `Recorder`: no prompt, words arrive as the take goes, and the take scores **79**, the same as the file.
- `-uiTest` uses a new folder and settings, wipes leftovers from an earlier run, leaves the real settings alone, and the seeded history loads in the real `HistoryStore`. `old` loads as old-format takes.
- `-roomSeed` casts the same room every time. `-villains` gives the exact number or the exact names (40 and 20 seeded rooms). Friendly rooms still have none.
- The placeholder clips exist, are 5 s long, and are only used when the switch is on.

## Known bugs now caught (recorded as expected failures, as in Stage 1)
- **A3**: an interruption mid-take (`-interruptAt 1.5`) throws the whole take away.
- **A3b**: an interruption after Stop, while the words are still coming, throws the finished take away.

Both were already confirmed in `design/review-build36/VERIFIED.md`. Each test also checks that the interruption reached the recorder, so the test can't pass by accident. Once a bug is fixed, its test turns red and the `XCTExpectFailure` must come out.

## New bugs found
None in the app. The one failure on the way was in my own test code: the seeded history's JSON came out with keys in a different order each time. It now uses sorted keys.

## CI
- Compile check `52387774164` (commit `58570a6`): **green**. It builds Debug, then Release. It checks that the Release app has no `TestFixtures` folder and none of the test-switch text, and that the Debug app does have both (otherwise the check would prove nothing).
- Tests `52387778054` (commit `58570a6`, attempt 2; attempt 1 never got a macOS machine): 102 tests, 1 unexpected failure (the JSON key order above), with all 12 expected failures (Stage 1's 10, plus A3 and A3b). That run gave the scores that are now pinned.
- **Final, commit `5e4b693`: both green** (attempt 3 each; attempts 1 and 2 never got a macOS machine). Compile check `52394437903`: Debug and Release built, Release clean. Tests `52394439274`: **102 tests, 0 unexpected failures**, the 12 expected failures listed above, and the scoring harness's noise, hum, music and singing checks all "no score".

## Not tested, and why
- **The switches in a running app driven from outside** (launching with arguments, tapping by identifier, the animations really off, onboarding skipped on screen): that is Stage 3's job. The unit tests call the same code directly.
- **The Room playing placeholder clips on screen**: only checked as files, not watched playing.
- **The real speech recogniser on fake-mic audio** (`-fakeMic` without `-fakeTranscript`): not tested. The simulator's recogniser is unreliable; it stays a real-phone check.
- **A1, A2, A4, A12** are not covered yet. They need the real recogniser (A1, A4, A12), or the result screen flow (A2, Stage 3). `-fakeTranscriptDelay` can stand in for a slow recogniser, but the fake does not copy the 4-second cut-off, so A12 itself is not shown.
- **Microphone change mid-take** (headphones) and **going to the background**: no switch for these yet.
- **The espeak voice is not a human voice.** Its Expression scores are low (40 to 45) because it is flat. The pinned totals are for checking that nothing changes, not for judging the scoring.
- **Scores pinned on one runner image.** A new Xcode or simulator could shift them a little (for example the AAC decoder). If one moves, check why before changing the number.

## Independent review (read-only, after the green runs)
Release/App Store build: clean. No switch can be reached in Release, and Debug builds with no switch behave as before.
Three small Debug-only issues, each needing a typo'd or unusual test switch, left for the Mac session:
1. TestHooks.swift ~142/265: `-interruptAt inf` or a huge number crashes (UInt64 overflow). Add an upper bound.
2. TestHooks.swift ~283: `-villains hostilia,hostilia` keeps duplicates. De-duplicate.
3. SpeechSession.swift `begunAt`/`cannedSoFar`: an unlocked read and write with `-fakeTranscript`. Harmless, but Thread Sanitizer may flag it.
Not checked: whether the `-uiTest` settings suite reaches sheets and full-screen covers (matters for Stage 3).
