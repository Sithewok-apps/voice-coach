# Build notes — Voice Score v1 (builder → reviewer)

Written on Linux with **no Swift compiler**. Nothing here has been compiled or run on a device. The first real compile is on CI.

## What was built
- `project.yml`, `.github/workflows/testflight.yml`, asset catalog (icon 1024×1024 RGB, accent colour), `PrivacyInfo.xcprivacy` — all mirror move-to-reminders.
- `VoiceCoach/Chassis/` (generic, no voice code): `Entitlements`, `SubscriptionText`, `PaywallView`, `OnboardingView`, `Streak`, `ShareCard`, `SettingsView`.
- `VoiceCoach/Voice/`: `Recorder` (+ `AudioCapture`, `SpeechSession`), `PitchTracker` (YIN), `Envelope`, `Analyzer`, `Scoring`, `Tips`, `Plan`/`PlanData`/`Passages`/`PlanProgress`, `DrillPlayerView`/`DrillGuides`, `HistoryStore`.
- `VoiceCoach/Screens/`: `RootView` (onboarding → paywall once → tabs), `TodayView`, `CheckFlowView`, `RecordPanel`, `ResultView`, `ScoreCardView`, `ScoreViews`, `ProgressTab`.
- `AppConfig.swift` holds product IDs, links, paywall and onboarding copy.
- Models are `ObservableObject` + `@Published` on `@MainActor`, as in the sibling app (not the `@Observable` macro).

## Scoring (all in `Voice/Scoring.swift`, measurements in `Analyzer.swift` and `Envelope.swift`)
| Sub-score | Measurement | 0–100 mapping | Weight |
|---|---|---|---|
| Pace | words ÷ speaking minutes (first to last speech) | 100 at 140–170 wpm; straight line to 0 at 80 and at 240 | 0.25 |
| Fillers | filler words and phrases per minute (spec list, plus "umm", "uhm", "uhh") | 100 at ≤1/min; straight line to 0 at 12/min | 0.20 |
| Expression | standard deviation of pitch in semitones around the median (values >9 st from the median dropped as octave slips) | 0 at 0.5 st; 100 at ≥3.0 st | 0.20 |
| Steadiness | half pauses, half loudness. Pauses: share of speaking time in pauses ≥0.3 s — 100 at 8–25%, eases to 60 at 0%, falls to 0 at 55%, minus 15 per pause ≥2 s (max 45). Loudness: spread of 1-second speech levels — 100 at ≤2 dB, 0 at ≥8 dB | as described | 0.20 |
| Clarity | mean `SFTranscriptionSegment.confidence` over words with confidence > 0 | 0 at ≤0.55; 100 at ≥0.92 | 0.15 |

- Voice Score = weighted mean of the sub-scores that could be measured (weights re-normalised when some are skipped), summed in fixed `Metric.allCases` order and rounded. "Weak" (gets a tip) = under 70.
- Speech frame = within 25 dB of the 95th-percentile 20 ms frame level; takes under 8 s, or with loud frames under −60 dBFS, or under 1 s of speech, return an error instead of a score.
- Pitch: YIN, threshold 0.15, signal averaged down to ~16 kHz, 25 ms window, 20 ms hop, 60–400 Hz, frames quieter than 10% of the loud-frame RMS are unvoiced; needs ≥1 s of voiced frames.
- Drill targets: 60 in week 1, 70 in week 2, 80 in week 3.
- Determinism: `Analyzer.analyze` is a pure function of the `Recording` (samples + transcript). No randomness, no clock. Passage choice is by history count, not random.
- These thresholds are first guesses from general speech norms. They have not been tuned on real voices.

## What was checked here
- A Python port of the pitch and pause maths on synthetic tones (`../vc-tools/port_test.py`): flat tones give 0 st spread, ±2 st vibrato gives 1.42 st, a one-octave glide 3.45 st, three inserted pauses are found with the right lengths, noise gives no pitch. This checks the algorithm, not the Swift.
- Crude brace/quote balance, no force unwraps, every Swift file under 160 lines, subtitle 30 chars, keywords 94 chars.

## APIs I am less than fully sure of
- `Voice/SpeechSession.swift:8,15` — `AVAudioApplication.shared.recordPermission` (cases `.granted/.denied/.undetermined`) and `AVAudioApplication.requestRecordPermission { }` (iOS 17 class method with completion handler). Fallback if it fails: `AVAudioSession.sharedInstance().requestRecordPermission`.
- `Chassis/SubscriptionText.swift:10-16,42-58` — `Product.SubscriptionPeriod.Unit` (`.day/.week/.month/.year`) and `Product.SubscriptionOffer.PaymentMode` (`.freeTrial/.payAsYouGo/.payUpFront`) are compared with `==` rather than `switch`, so it compiles whether they are enums or structs with static members.
- `Chassis/Entitlements.swift:51` — `await subscription.isEligibleForIntroOffer` inside an `if let …, await …` condition (instance async property on `Product.SubscriptionInfo`).
- `Voice/Recorder.swift:41-44` — Combine `.sink` closure in a `@MainActor` init calling a main-actor method synchronously (relies on the closure inheriting main-actor isolation in Swift 5 mode).
- `Voice/Recorder.swift:90` — `guard let self, …` inside a `while` loop in a `[weak self]` task.
- `Voice/AudioCapture.swift:49` — tap block captures a non-Sendable `SFSpeechAudioBufferRecognitionRequest`; a warning at most in Swift 5 mode. `AudioCapture` and `SpeechSession` are deliberately not main-actor types so the tap and recogniser callbacks are never main-actor closures (avoids the Swift 6 runtime isolation crash on audio threads).
- `Chassis/ShareCard.swift:11` — `ImageRenderer.proposedSize = ProposedViewSize(width:height:)`.
- `Voice/DrillGuides.swift:10` — `TimelineView(.periodic(from:by:))` and `context.date`.
- `Screens/ProgressTab.swift:19,40` — `ContentUnavailableView(_:systemImage:description:)`; Swift Charts `Chart(data) { LineMark; PointMark }` + `.chartYScale(domain: 0...100)`.
- `Voice/DrillPlayerView.swift:24-25` — switch over an optional enum with `.some(.scored)` patterns that ignore associated values.
- `Screens/TodayView.swift` `card(_:)` — generic `@ViewBuilder` helper passed straight to `VStack(alignment:spacing:content:)`.
- `@MainActor` is written on the screen structs. It is redundant with newer SDKs (where `View` is main-actor) and is there so helper methods compile with older ones.
- XcodeGen: `GENERATE_INFOPLIST_FILE: NO` with `info.path` (copied from the sibling). `Info.plist` is generated by `xcodegen generate` and is not in this folder.

## Runtime risks and things not tested
- Nothing has run on a device: audio session, engine tap, permissions, interruptions, on-device speech, StoreKit, share sheet, charts.
- On-device recognition often drops "um"/"uh", so the Fillers score may flatter people. Some iOS versions have reset the partial transcript after a pause; this code keeps the latest non-empty result and does not stitch results together.
- `SFTranscriptionSegment.confidence` is 0 on partial results. If the final result doesn't arrive within 4 s after stopping (`SpeechSession.finish`), Clarity is skipped and the user is told.
- Real-voice pitch quality (creaky voice, noise, very high or low voices) is untested; so is the 25 dB speech threshold in noisy rooms.
- `.measurement` audio mode (as in Apple's speech sample) turns off automatic gain; quiet talkers on some devices may read as "no speech".
- Speech recognition is fixed to `en-US` (`Recorder.locale`); fillers and pace targets are English-only.
- Interruptions (calls, Siri) cancel the take with a message. Route changes (plugging in headphones mid-take) and media-services resets are not handled.
- Analysis of a 30 s take runs off the main thread; expected well under a second in release builds, slower in debug.
- StoreKit needs the two subscriptions in one group in App Store Connect. Until they exist the paywall shows "not available" with a retry, and the app stays free.

## Decisions where the spec was silent or I deviated
- **Free tier:** free users can record as often as they like and always see the total plus one sub-score (the first measured, normally Pace), as the build brief says. The spec's "first Voice Score only" limit is not enforced. History is always saved locally but only shown to Pro.
- **Onboarding → paywall:** after the quiz summary the paywall appears once, with "Not now".
- **Plan data** is static Swift (`PlanData.swift`), not a JSON file. The plan advances one day per calendar day.
- **Metronome** is a visual pulse only, because the audio session is record-only while the microphone is live.
- **Breathing drills** are timed, not recorded or scored.
- **Links:** privacy and support URLs in `AppConfig.swift` assume a public repo `Sithewok-apps/voice-coach`. Terms link is Apple's standard EULA. Both need the owner's confirmation.
- The onboarding "focus" answer is saved but not yet used to personalise the plan.

## Reviewer: look at these first
1. `Voice/Recorder.swift`, `AudioCapture.swift`, `SpeechSession.swift` — concurrency, the stop/cancel/auto-stop state machine, permission paths.
2. `Chassis/Entitlements.swift`, `SubscriptionText.swift`, `PaywallView.swift` — StoreKit 2 names, and subscription wording against App Review guideline 3.1.2.
3. `Voice/PitchTracker.swift`, `Envelope.swift` — index bounds in the unsafe-buffer loops.
4. Memberwise initialisers of views used across files (private wrapped properties with defaults are fine; a plain `private var x = …` would make the initialiser private — none found).
5. Copy: `AppConfig.swift`, `Tips.swift`, `Plan.swift`, `APP_STORE.md` for claims (no "deeper voice", no medical claims, no fake urgency).
