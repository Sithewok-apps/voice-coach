# Review A — recording, audio, analysis/scoring, voice print, portrait camera, app plumbing

Reviewer A, branch `wip/stage-fright` (build 36, HEAD eb54972). Read-only review; no compiler, no device. Nothing in the repo was edited.

Severity counts: crash 0 · data-loss 3 · wrong-result 3 · minor 4 · weak-spot 4 (14 total)

Overall: the recording path is careful. It uses a run counter against stale timers, a lock around the audio-thread buffers, a fresh engine for each take, the camera kept away from the audio session, atomic history writes, and lossy decoding for each entry. I found no crash I could trigger by reading. The main risks are in what the platform does on a real phone: the speech recogniser over long takes, and English locales other than US. The other risk is that takes are thrown away in situations where they could be kept.

---

## 1. Long takes: transcript may hold only the last stretch of speech (wrong-result) — confidence MEDIUM (depends on iOS behaviour)
- `VoiceCoach/Voice/SpeechSession.swift:230-244` (`handle`). Each result **replaces** `words` with `result.bestTranscription.segments` (`if !latest.isEmpty { words = latest }`). An `isFinal` result sets `finished = true` even while audio is still being sent.
- What goes wrong: developers widely report that on iOS 18+ on-device recognition, after a pause of a second or two, the recogniser "starts again". Either it sends `isFinal` for the stretch so far and then new partials hold only the new utterance, or `bestTranscription` resets. If that happens here, every later partial overwrites the earlier words. At the end, `words` holds only the speech after the last pause. Also `finished` is already true, so `finish()` returns at once and never waits for the real final result.
- Trigger: own speech of about 2 minutes (`Recorder.speechLimit` = 180 s) with normal pauses between paragraphs. Expected on an affected iOS: Pace and Fillers measured on the tail only, a "transcript stopped before you did" note, a marked-up script missing most words, and Composure "by words" skipped. Worst case: `Analyzer.score` returns `.fewWords`. With `seconds` = the span the words cover this may still pass, but if the tail is short it fails, and the whole take is lost (see #3).
- HANDOFF already lists "whether recognition stops near 60 s" as not tested. This is the same unknown, and it matters much more now that takes can run 3 minutes.
- Fix direction: keep finished stretches and append new ones. When a result is final, or its first segment's timestamp is earlier than the previous last segment's, move the current words into a "done" list. Then `words = done + latest`. Test on a real phone with a 2–3 minute take that has pauses.

## 2. A failed score throws the whole take away, audio included (data-loss) — confidence HIGH
- `VoiceCoach/Screens/CheckFlowView.swift:363-400`: `TakeAudio.keepInBackground` and `history.add` run only in the `.success` branch. Every `.failure` (`tooShort`, `noSpeech`, `fewWords`, `notSpeech`, `cantFollowVoice`) drops `recording.samples`.
- Trigger: speech recognition is off (permission refused) → every take gets `.fewWords`. Or #1 / #4 happens. Or the user rehearses a 3-minute wedding toast in a noisy room and the classifier gets `share < 0.5` → `.notSpeech`. In each case the user loses a 3-minute rehearsal, and there is nothing to play back, so "hear yourself back" has nothing.
- Not a code error, but for the own-speech feature (longer takes) it is the costliest result. Suggest: still save the audio (and maybe an entry with no score), at least for own speeches.

## 3. Interruptions, background and mic changes drop the entire take, even near the end (data-loss / weak-spot) — confidence HIGH
- `Recorder.swift:161-175` (interruption → `cancel()`; engine configuration change → `cancel()`), and `Screens/RecordPanel.swift:156-164` (background → `recorder.cancel()`).
- Triggers:
  - 2:50 into a 3:00 speech, a call rings, or Siri or an alarm fires → the take is discarded with "The recording was interrupted".
  - 2:50 in, AirPods connect or wired headphones are plugged in (`AVAudioEngineConfigurationChange`) → discarded.
  - 2:50 in, the user presses the side button (screen locks → `.background`) → discarded.
- `AudioCapture` still holds the samples captured so far (`stop()` returns them), so the partial take could be kept and scored ("stopped early at 2:50"). For 30-second takes this was fine; for 3-minute takes it is a weak spot users will hit.
- Sub-case, a real bug (minor, HIGH confidence): `handleInterruption` runs while `phase == .finishing`, because `isBusy` includes `.finishing`. So after the user has already tapped Stop, an interruption during the ≤4 s transcript wait (`SpeechSession.finish(timeout: 4)`) throws away a **finished** take. Trigger: tap Stop at the end of a long take, and a Siri or alarm interruption arrives within 4 s. Fix: guard `phase == .recording || phase == .starting` in `handleInterruption`.

## 4. Speech locale fixed to en-US: no total for users whose phones lack the en-US on-device model (wrong-result) — confidence LOW-MEDIUM (guess on asset availability)
- `Recorder.swift:25` `static let locale = Locale(identifier: "en-US")`, together with `SpeechSession.make` (`SpeechSession.swift:176`): if `supportsOnDeviceRecognition` is false, there is no transcript. The Voice Score then always fails with `.fewWords` ("This iPhone can't turn speech into text on the device…").
- Trigger (guess): an iPhone set to English (UK/Australia/India), or to another language with dictation in that language only. Whether such a phone has the en-US on-device model is not guaranteed. If it does not, every scored take fails and is discarded (#2), and the core feature does not work for those users.
- Suggest: if `Locale.current` is an English variant whose recogniser supports on-device recognition, use it; otherwise fall back to en-US. Test on a phone set to UK English.

## 5. Unreadable history file is treated as "no history" and then overwritten (data-loss) — confidence MEDIUM on the mechanism, LOW on the trigger
- `VoiceCoach/Voice/HistoryStore.swift:238-252`. `guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return }`: a read error (not just "file missing") leaves `entries = []` and makes **no** backup. The next `add()` (`:254-268`) writes a one-entry `history.json` over the real one.
- Separately, when the JSON is corrupt or truncated, `saved` is `[]`. A backup is made, but the app never offers to restore it. The user sees all prints, scores and progress gone, and the next take makes it permanent in `history.json`.
- Trigger: a read failure at launch, for example a prewarmed or early launch before first unlock after a reboot (protected data not yet available), or a damaged file. Rare, but the result is total loss of history.
- Suggest: if the file exists but can't be read or decoded, refuse to save (set `saveFailed`) instead of overwriting.

## 6. Adding a non-optional field to a saved type will silently and permanently erase old prints (data-loss, latent) — confidence HIGH on the mechanism, no current trigger
- `HistoryStore.swift:175-185` decodes `take` and `extras` with `try?`. `VoiceprintData` (`gaps: [Gap] = []`), `TakeExtras` (`oneTake = false`, `curveballs = []`, `composure = []`, `Pressure/Stakes.swift:176-190`) and `Measures` (`speakingSeconds = 0`, `pauseCount = 0` …) use synthesized `Codable`. Synthesized decoding **ignores default values**: a missing key throws.
- Effect: the first time a later build adds a non-optional field, every older take's `take` (print, words, measures) or `extras` decodes as nil. The next `save()` re-encodes those entries without it, so the data is gone for good, and no backup is made, because the entry itself decoded.
- Today all of these fields arrived in the same commit (a25c5b0 / 003587b, 2026-12-03), so nothing breaks yet. This is a trap for the next build. Suggest: make new fields optional, or write custom `init(from:)` with `decodeIfPresent ?? default`.

## 7. Tapping a mark right after the result opens says the recording is gone (minor) — confidence MEDIUM
- `CheckFlowView.swift:387` saves the audio in a detached `.utility` task *after* the result screen is set. `TakePlayer.swift:50-52` then reports "That recording is no longer on this iPhone." if the file isn't there yet.
- Trigger: a 3-minute take (about 8.6 M samples; float copy plus AAC encode on utility priority, slower on older phones). Tap a mark in the marked-up script within the first second or so. The message is wrong and alarming. Save-to-disk failures (#8) give the same message.

## 8. Storage full / audio save failure is silent (minor) — confidence HIGH
- `TakeAudio.save` returns false and `keepInBackground` ignores it (`TakeAudio.swift:36-41`). History failures *are* shown (`saveFailed`), audio failures are not. Trigger: a nearly full phone → take saved with scores, but "hear yourself back" and Before/After say the recording "is no longer on this iPhone".
- Related: the Recordings folder is `FileProtectionType.complete` (`:89`, `:100`). If the user locks the phone right after Stop on a long take, the write can fail once the lock keys are dropped (about 10 s) → the same silent loss. Guess-level; `.completeUnlessOpen` would avoid it.
- Leftover `.part.m4a` files after a kill mid-encode are never cleaned up (only "Delete all" removes them). Small leak.

## 9. Microphone permission text is out of date (minor) — confidence HIGH
- `project.yml:67` NSMicrophoneUsageDescription: "records you speaking for up to about a minute". Own speeches now record up to 3 minutes (`Recorder.speechLimit`), and PRIVACY.md already says "up to 75 seconds, or 3 minutes". This is the text in the system permission prompt, which App Review compares with behaviour.

## 10. Onboarding promises fewer "like"s, but "like" is not counted (minor) — confidence HIGH
- `AppConfig.swift:20` (quiz option "Fewer “um”s and “like”s") vs `Analyzer.swift:7-11` (like/you know dropped from fillers on purpose). The user picks this goal and the app never measures it.

## 11. History JSON rewritten in full on the main thread after every take (weak-spot) — confidence MEDIUM
- `HistoryStore.save()` (`:254-268`) encodes and writes *all* entries synchronously on the main actor. `load()` runs in `init` from `@StateObject` at launch. Each entry now carries up to about 450 timed words (3-minute takes) plus 300 print numbers, so about 30–40 KB per long take. After a few hundred takes this is several MB each time, causing a hitch on the result screen and slower launch. Not urgent; worth moving off the main thread before people use it for months.

## 12. Transcript wait can still time out on long takes (weak-spot) — confidence LOW (guess)
- `SpeechSession.finish(timeout: 4)`: if on an older phone the final result for a 3-minute take takes longer than 4 s, the task is cancelled and the last partial is used. Partial results can have weaker word timings and confidence (Clarity). The app copes, but the timeout was sized for 30 s takes.

## 13. Hard-coded behaviour that holds up (checked, no finding)
- Mic refused: `Recorder.start` → `.microphoneDenied`; mic revoked while the app runs → iOS ends the app, and the next start reads `.denied`. OK.
- Silence-only take: `Envelope.measure` → nil, or `.noSpeech`. A take under 8 s → `.tooShort` (Recorder minimum 5 s). No divide-by-zero in Envelope, PitchTracker (`frames ≥ 1` guarded), TakeShape, Scoring (`ramp`/`whole` guard non-finite), or Composure (range guards).
- Take at the limit: the timer stops at `maxSeconds`, and the buffer is capped at `maxSeconds + 1` s. Memory about 35 MB at 48 kHz for 3 min (plus one copy for encoding). Acceptable.
- First launch: no history file → empty, no backup made. Streak and UserDefaults default to 0. OK.
- Bluetooth: category `.record` without `.allowBluetooth`, so the built-in mic is used even with AirPods (good for scoring). An output-only BT connect may still trigger a config change → #3.
- Mirror and Talking Portrait never run together (`RecordPanel.swift:90-95`). Both set `automaticallyConfiguresApplicationAudioSession = false`. No front camera → no input → nothing starts, and the portrait shows unchanged. Camera refused → `isAllowed` false, so nothing starts.
- No Apple Intelligence: `AudienceQuestion.isAvailable` checks `SystemLanguageModel.default.isAvailable` behind `#available(iOS 26)`. Errors (including guardrail refusals) become `failed = true` in QuestionView. OK.
- Threading: AudioCapture and SpeechSession state is under locks; Recorder and HistoryStore are `@MainActor`; PortraitCamera state stays on its queue, and `picture` is set on main and guarded by `live`.

## 14. Possible conflict, outside my area (guess)
- The Room's muted `AVQueuePlayer`s (`Room/RoomPlayback.swift`) play while the session category is `.record`. I could not confirm whether video playback keeps running or stalls under a record-only category on device. HANDOFF says live Room behaviour while speaking is untested. Worth watching in the first real-phone run.

---

## What I did NOT check
- Nothing compiled or run (no Swift compiler, no device). All findings come from reading the code. #1, #4, #12 and #14 depend on iOS behaviour I could not test.
- `PortraitComposer.swift` drawing maths and `FaceSteadier` were not read in detail (only threading and lifecycle in `Portrait.swift`).
- `VoiceType`, `VoiceTypeRules`, `VoiceTypeCopy`, `AdaptivePlan`, `PlanProgress`, `Tips`, `DrillGuides`, `Passages`, `ComposureText` and `Chassis/OnboardingView`, `SettingsView`, `SettingsGear`, `ShareCard`: skimmed or not read; no crash-prone indexing seen in what I opened.
- Reduce Motion and large text: not checked (mostly UI files outside this area).
- `OwnSpeechStore` persistence (Speeches/, another reviewer's area) has a `saveFailed` pattern like HistoryStore and probably the same #5 risk. Not verified.
- The marked-up *script* for own speeches (ScriptCheck / Markup against the typed text) and target-time UI live in Screens/Speeches. Only the Voice-side `Markup.swift` was checked.
