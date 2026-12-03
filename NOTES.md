# Build notes — Voice Score (working name "Voiceprint", not confirmed)

Written on Linux with **no Swift compiler**. Version 1 compiled on CI. The second pass below (review fixes and the "Voiceprint" restyle) has **not** been compiled or run on a device yet.

## Second pass: what changed
**Review fixes (job 1)**
- `Analyzer`: a take needs ≥6 s from first to last speech sound (else "too short"), and either ≥8 recognised words or ≥1.5 s of voiced sound (else "no speech"). Pace, Fillers and Clarity are skipped under 8 words. Silence, room noise and one-second takes get no score.
- `Passages`: no filler words left in anything the user reads or is prompted with ("would like to" → "want to", "skill you know well" → "skill you are good at"). Checked every passage, prompt and tongue-twister against the filler list.
- `Recorder.stop`: the speech session is taken out of the property before the `await`, so a take that starts meanwhile can't lose its session.
- `AudioCapture` observes `.AVAudioEngineConfigurationChange` (registered after the engine starts); `Recorder` cancels the take with a message. 
- `HistoryStore`: an undecodable `history.json` is renamed `history.bad.json` before anything else is saved.
- `Streak`, `PlanProgress`: `Calendar.autoupdatingCurrent`.
- Pace: full marks from 130 wpm (tips say "130 to 170").
- `PaywallView`: `.onChange(of: isPro, initial: true)` clears the message and dismisses. `RootView`: the paywall sheet hangs off a `Group` around the onboarding `if/else`. `Entitlements`: an unverified purchase sets "We couldn't confirm the purchase. Tap Restore purchases."
- Onboarding summary is now "How it works" and promises nothing personalised (the quiz answers still change nothing; the chosen goal is only echoed back).

**Voiceprint restyle (job 2)**
- New `VoiceCoach/Design/`: `Theme.swift` (colours, gradients, `GlowBackground`, `PrimaryPillStyle` / `.voicePrimary`, `QuietPillStyle` / `.voiceQuiet`, `themeCard()`, `displayFont()`, `capsLabel()`), `VoiceprintShape.swift` (pure geometry), `VoiceprintView.swift` (`VoiceprintView`, `VoiceprintPainter`, `FormingVoiceprint`).
- New `Voice/VoiceprintData.swift` (the numbers a print is drawn from; `Analysis.voiceprint`) and `Voice/VoiceType.swift`.
- Restyled: record screen (live print with the record button in its centre, pill switch in place of the segmented control), result screen (print draws in, "YOUR VOICE IS" + type, chips, locked chips open the paywall), share card (print, type, score, app name only), onboarding (step bar, sample print on the welcome page, cards), paywall, Today (own header, system title bar hidden), tab tint. Settings, Progress and drills only got the dark background, theme colours and pill buttons; their navigation titles are still the plain system font.
- Dark only: `.preferredColorScheme(.dark)` on the root view plus `UIUserInterfaceStyle: Dark` in `project.yml`. Accent colour asset is now pink `#FF2E93`.
- Fonts: system font only. Display text is `.fontWidth(.expanded)` + black weight; labels are monospaced caps with tracking.
- Removed because nothing uses them now: `ScoreRing`, `LevelMeter`, `ScoreCardRow` (the share card no longer lists sub-scores). `SubScoreRow` stays for drills.
- App icon: `tools/make_icon.py` (Python PIL + numpy, a port of `VoiceprintShape`) writes the 1024×1024 RGB icon; `python3 tools/make_icon.py icon out.png` reproduces it byte for byte, `… preview out.png` draws a sheet of sample prints. The script is the only "run" the drawing maths has had.
- `Chassis/` now uses `Design/Theme.swift` for its look but still has no voice code: the welcome-page artwork is passed in by `RootView` as `OnboardingView(hero:)`.

## Voiceprint: how the data maps to the picture
Built in `VoiceprintData.make` (pure; called once by `Analyzer.analyze`), drawn by `VoiceprintShape` + `VoiceprintPainter`. Same take, same picture.
| Part of the picture | Driven by |
|---|---|
| Outline of the blobs | **Pitch contour**: F0 as semitones from the speaker's median, octave slips (>9 st) dropped, unvoiced gaps filled in a straight line, trimmed to first–last voiced frame, divided by 2 × its own spread and clamped to −1…1, averaged down to 180 points. If there is too little pitch, the loudness envelope is used instead. |
| Number of lobes | **Pace**: 4 lobes under 100 wpm, one more per 20 wpm, 9 from 180 wpm; 6 when pace is unknown. The take is cut into that many equal slices; each lobe's height is that slice's mean pitch relative to the other slices. |
| How far the blobs reach | **Expression** score: amplitude = 0.4 + 0.6 × score/100. A flat voice gives a tight, round print; a lively one a wide, spiky one. |
| Tick lengths (120 ticks) | **Loudness envelope**: 20 ms frame levels over the top 40 dB of the take, averaged to 120 points. Pauses show as short ticks. |
| Inner (yellow) layer | Half pitch contour, half loudness, stretched over its own range; **Steadiness** widens its base (+0.05 R at 100). |
| Edge sharpness | **Clarity**: blur radius 0.01 R at 100, 0.03 R at 0. |
| Tick brightness | **Fillers**: opacity 0.5 + 0.4 × score/100. |
- Three layers, back to front: cool (cyan→blue), warm (coral→pink), sun (yellow→orange). Each reads the same take starting a third of a turn further round; the warm layer runs anticlockwise and its lobes are shifted by half a lobe. Radius = base + reach × amplitude × value; bases 0.36/0.33/0.28 R, reaches 0.47/0.42/0.30 R; ticks start at 0.76 R; score disc 0.245 R.
- Blending: the layers lie over each other at 85/80/75% opacity (as in the mockup, where only the group is screened), and the whole canvas is `.blendMode(.screen)` onto the page. Screen-blending the layers with each other was tried in the Python preview and washed the middle out to white.
- `progress` (0…1) is how much of the circle has formed. Live recording: `VoiceprintData.live` spreads the microphone levels so far over the elapsed share of the circle (`RecordPanel` keeps the levels). Result screen: `FormingVoiceprint` runs `progress` 0→1 over 1.2 s with `TimelineView(.animation)`, then swaps to the static view; with Reduce Motion it shows the static view at once. Share card and welcome page use `progress` 1, no animation state.
- Unmeasured sub-scores count as 50 in the drawing.

## Voice types (`Voice/VoiceType.swift`)
First rule that fits wins. A skipped measurement never satisfies a rule.
1. **The Firecracker**: pitch spread ≥ 2.5 st and pace ≥ 165 wpm.
2. **The Storyteller**: pitch spread ≥ 2.5 st.
3. **The Spark**: pace ≥ 165 wpm.
4. **The Sage**: pace < 120 wpm and ≥ 15% of speaking time in pauses.
5. **The Velvet**: pitch spread < 1.5 st and pace < 140 wpm (or pace unknown).
6. **The Anchor**: Steadiness score ≥ 75.
7. **The Navigator**: ≤ 2 fillers a minute.
8. **The Diplomat**: everything else.
- Pitch level (median Hz) deliberately does **not** pick the type, because it would mostly sort people by sex. It only adds a line under the description: low (<130 Hz), middle, or high (≥200 Hz) "in the speaking range, around N Hz".
- Each description states only what its rule guarantees (reworded where a rule can be met with pace unknown). No population statistics anywhere. "The Whisper" was renamed "The Velvet" because absolute loudness isn't measured (automatic gain is off and levels are relative to the take).
- Free users see the print, type, description, total and one sub-score chip; the type's growth tip and the other chips are Pro. Thresholds are first guesses, untuned.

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
| Pace | words ÷ speaking minutes (first to last speech) | 100 at 130–170 wpm; straight line to 0 at 80 and at 240 | 0.25 |
| Fillers | filler words and phrases per minute (spec list, plus "umm", "uhm", "uhh") | 100 at ≤1/min; straight line to 0 at 12/min | 0.20 |
| Expression | standard deviation of pitch in semitones around the median (values >9 st from the median dropped as octave slips) | 0 at 0.5 st; 100 at ≥3.0 st | 0.20 |
| Steadiness | half pauses, half loudness. Pauses: share of speaking time in pauses ≥0.3 s — 100 at 8–25%, eases to 60 at 0%, falls to 0 at 55%, minus 15 per pause ≥2 s (max 45). Loudness: spread of 1-second speech levels — 100 at ≤2 dB, 0 at ≥8 dB | as described | 0.20 |
| Clarity | mean `SFTranscriptionSegment.confidence` over words with confidence > 0 | 0 at ≤0.55; 100 at ≥0.92 | 0.15 |

- Voice Score = weighted mean of the sub-scores that could be measured (weights re-normalised when some are skipped), summed in fixed `Metric.allCases` order and rounded. "Weak" (gets a tip) = under 70.
- Speech frame = within 25 dB of the 95th-percentile 20 ms frame level; takes under 8 s, or with under 6 s from first to last speech sound, or with loud frames under −60 dBFS, or under 1 s of speech, or with fewer than 8 words and under 1.5 s of voiced sound, return an error instead of a score. Pace, Fillers and Clarity need at least 8 recognised words.
- Pitch: YIN, threshold 0.15, signal averaged down to ~16 kHz, 25 ms window, 20 ms hop, 60–400 Hz, frames quieter than 10% of the loud-frame RMS are unvoiced; needs ≥1.5 s of voiced frames (75).
- Drill targets: 60 in week 1, 70 in week 2, 80 in week 3.
- Determinism: `Analyzer.analyze` is a pure function of the `Recording` (samples + transcript). No randomness, no clock. Passage choice is by history count, not random.
- These thresholds are first guesses from general speech norms. They have not been tuned on real voices.

## What was checked here
- A Python port of the pitch and pause maths on synthetic tones (`../vc-tools/port_test.py`): flat tones give 0 st spread, ±2 st vibrato gives 1.42 st, a one-octave glide 3.45 st, three inserted pauses are found with the right lengths, noise gives no pitch. This checks the algorithm, not the Swift.
- Crude brace/quote balance, no force unwraps, every Swift file under 180 lines, subtitle 30 chars, keywords 94 chars.
- Second pass: bracket balance on every Swift file; each new type and function defined exactly once; no reference left to a removed symbol; the voiceprint maths rendered through the Python port (`tools/make_icon.py preview`) for flat, medium and lively sample data, half-formed and empty.

## Second pass: lines most likely to fail compiling
- `Design/VoiceprintView.swift:93,96` — `GraphicsContext.addFilter(.blur(radius:))` and `.radialGradient(Gradient, center:startRadius:endRadius:)` on a copied context; `:27` `Canvas { }.blendMode(.screen)`; `:124` `TimelineView(.animation)`.
- `Voice/Recorder.swift:71-73` — `Task { @MainActor [weak self] in … }` inside a `@Sendable` closure stored on `AudioCapture`; `Voice/AudioCapture.swift:62-66` — `addObserver(forName: .AVAudioEngineConfigurationChange, object:queue:)`.
- `Design/Theme.swift:84-85,143,149,155-157` — `.font(.system(.headline, design: .default, weight: .heavy))`, `.fontWidth(.expanded)`, view-level `.monospaced()` and `.tracking(_:)` (all iOS 16); `:80,101` `@Environment(\.isEnabled)` inside a `ButtonStyle`.
- `Screens/TodayView.swift:29` — `.toolbar(.hidden, for: .navigationBar)`. `Chassis/PaywallView.swift:158` — view-level `.underline()`; `:69` `onChange(of:initial:_:)`.
- `Chassis/OnboardingView.swift:25` — `var hero: AnyView? = nil` between two `let`s, called from `Screens/RootView.swift:26-29` with a trailing closure for `onFinish`; `:69` `ForEach(0...lastStep, id: \.self)`.
- `Screens/ResultView.swift:44` — `.dateTime.day(.twoDigits).month(.abbreviated)`; `:117` `LazyVGrid` with `GridItem(.adaptive(minimum:))`.
- `Design/VoiceprintShape.swift:98-99` — `out[0..<formed].min()`. `Chassis/SettingsView.swift:37-46` — `.listRowBackground` on a `Section`, `.scrollContentBackground(.hidden)`.

## APIs I am less than fully sure of (first pass; these compiled on CI)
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
- Interruptions (calls, Siri) cancel the take with a message. A hardware change that restarts the engine (headphones with a microphone plugged in mid-take) now cancels the take with a message too. Untested on a device: if `AVAudioEngineConfigurationChange` also fires right after a normal start on some iPhone, every take would be cancelled; the observer is registered after `engine.start()` to avoid that. Media-services resets are not handled.
- Voiceprint look is untested on a device: blur and screen blending cost, the 20-per-second live redraw while recording, and whether `.blendMode(.screen)` on the canvas blends with the page behind a `ScrollView` the way the Python preview assumes. If it doesn't, the print still draws, just without the extra glow.
- White lettering on the coral end of the gradient pill is about 2.6:1 on its own; labels are centred (over the pink, about 3.5:1), heavy, and carry a soft shadow. Every other text colour is 7:1 or better on the background.
- With an 88-point record button, the live print's centre disc (about 83 points on a 340-point print) is slightly smaller than the button. Intended, but check it looks right.
- `ImageRenderer` renders the share card in its default (light) environment; all colours on the card are explicit.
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
