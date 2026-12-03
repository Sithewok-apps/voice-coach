# Build notes — Voice Score (working name "Voiceprint", not confirmed)

Written on Linux with **no Swift compiler**. Version 1 and the second pass compiled on CI; the third pass (the "pressed" restyle) is the commit this pass started from. The fourth pass below has **not** been compiled or run on a device.

## Fourth pass: marked-up words, adaptive practice, before and after, new pricing (2026-12-03) — not compiled yet

**Products for App Store Connect** (IDs in `AppConfig.products`; the types must be exactly these)
| Product ID | Type | Price | Notes |
|---|---|---|---|
| `com.sithewok.voicecoach.weekpass` | **Non-renewing subscription** | $4.99 | Pro for 7 days from `purchaseDate`; the app computes the end |
| `com.sithewok.voicecoach.monthly` | **Auto-renewable subscription**, 1 month | $9.99 | No introductory offer (the paywall no longer describes one) |
| `com.sithewok.voicecoach.lifetime` | **Non-consumable** | $49.99 | Highlighted, chosen by default |
The old `…weekly` and `…yearly` IDs are gone from the code.

**Pricing (`Chassis/`)**
- `ProPlan.swift` (new): `ProductCatalog` (the three IDs, `passDays`, `subscriptionName`), `PlanKind`, `ProPlan` (`free / pass(until:) / subscription / lifetime`), `PlanText` (all plan wording).
- `Entitlements.swift`: `isPro` is now computed from `plan`. `refresh()` reads lifetime and the running subscription from `Transaction.currentEntitlements`, and every pass from `Transaction.all` (also from `currentEntitlements`): revoked ones ignored, end = purchase date + 7 × 24 h, latest end wins. Priority lifetime > monthly > pass. A task sleeps until the running pass ends and refreshes; `RootView` refreshes whenever the scene becomes active. `canBuy`: the pass only on the free plan with no subscription running; monthly unless it is running or lifetime is owned; lifetime until owned. `buy` refreshes first and refuses what is not on offer. `restore()` = `AppStore.sync()` + `refresh()`, with a message that names the plan (or says when the last pass ended).
- `PaywallView.swift`: three cards with name and price from the `Product` and the terms spelled out ("7 days. Ends automatically. No renewal." / "Renews every month until you cancel. Cancel anytime in Settings.", period read from the product / "One payment. Yours forever."), Restore, Terms, Privacy. It closes when the plan changes (no longer on first appearance, so a pass or monthly holder can open it to upgrade). `RootView` skips the first-run paywall for someone who already has Pro.
- `SettingsView.swift`: plan name, a pass's end date and time, "See the other plans" unless lifetime, a warning when lifetime is owned while monthly still renews, and an `extra` section slot (used for Recordings).
- `SubscriptionText.swift`: trial and introductory-offer wording removed; `renewalLine` added.

**Your words, marked up**
- `Voice/TakeWords.swift` (new): `TimedWord` (text, start, duration from `SFTranscriptionSegment`, rounded to 10 ms) and `TakeWords` (words, or a note saying why recognition did not run). Saved in `SavedTake.spoken` and carried on `Analysis.spoken`. Old takes decode with `spoken == nil` (optional field, synthesised `Codable`). About 4 KB more per take in `history.json`.
- `Voice/Markup.swift` (new, pure): fillers from `Analyzer.fillerRanges` (the same rule as the Fillers score, so the highlight matches the count); pauses = gaps between one word's end and the next word's start: ≥ 0.4 s shown, ≤ 1.5 s "useful", > 2.5 s "freeze", in between shown in grey; rushed = any run of 12 words at ≥ 190 wpm, or at ≥ 1.4 × the take's own average and ≥ 150 wpm. If the words have no usable timing (a partial result can report every word at 0 s) only fillers are marked and the screen says so.
- `Screens/MarkedUpView.swift`, `MarkupParts.swift` (new): three counts, legend, the text as one `AttributedString`. Free plan: two lines (`lineLimit(2)`), counts as "—", then a locked panel that opens the plans. Opened from a button on every result (fresh or from the wall).

**Practice that adapts**
- `Voice/AdaptivePlan.swift` (new, pure): weakest sub-score of the latest take (ties: fixed `Metric` order) → breathing plus three `DrillKit` drills for it; texts rotate by calendar day; the reason line is built from the metric and score. Drill ids are `foryou-YYYYMMDD-metric-n`, day number 0, so they never advance Foundations. Target for drills on the focus metric: last score + 10, rounded down to 5, kept within 60…85; other drills 70.
- `Screens/PracticeView.swift` (rewritten), `PracticeCards.swift` (new): a FOR YOU / FOUNDATIONS switch. Pro starts on For you (falls back to the Foundations day, and says so, when there is no take); the free plan starts on Foundations (day 1 free, as before) and sees a locked card under For you.

**Before and after**
- `Voice/TakeAudio.swift` (new): each take's samples are written off the main thread as AAC `.m4a`, mono, at the microphone's sample rate, asking for 40 kbps (then 48, 32, then the encoder's default), into `Application Support/Recordings/<take id>.m4a`. The folder is created with `FileProtectionType.complete` and excluded from backups. Kept: the first take and the latest 30 (`HistoryStore.audioLeavers` lists the rest, deleted after each save). Audio is saved for free users too, so a later upgrade has a real "before".
- `Voice/TakePlayer.swift` (new): `AVAudioPlayer`, `.playback` session only while playing, stops on interruption, on headphones being unplugged, on leaving the screen and when the app leaves the foreground. End of playback is noticed by a 0.2 s loop (no delegate, so no `NSObject` subclass on the main actor).
- `Screens/BeforeAfterView.swift` (new): first take against latest (from the Prints tab once they are on different days; free plan → plans), two `PrintCard`s, play/stop under each or "No recording is kept for this take", score and sub-score changes as plain numbers.
- `Screens/RecordingsSettings.swift` (new): count, "Delete all recordings" with a confirmation, one-line privacy note. `PRIVACY.md`, the microphone and speech usage strings in `project.yml`, the line under the record panel and `APP_STORE.md` now say recordings and words are kept on the device.

**Lines most likely to fail compiling (fourth pass)**
- `Screens/MarkupParts.swift:24-40` — `AttributedString` scoped attributes (`part.swiftUI.foregroundColor / backgroundColor / font / underlineStyle = Text.LineStyle.single`). Fallback: drop `.swiftUI` or build the text from `Text + Text`.
- `Chassis/Entitlements.swift:75,83` — `for await … in Transaction.currentEntitlements` / `Transaction.all` with `guard case .verified(let t) = result, … else { continue }`; `:121` `Task.sleep` for the pass expiry.
- `Voice/TakeAudio.swift:104-112` — `[String: Any]` settings with `kAudioFormatMPEG4AAC`, `AVAudioFile(forWriting:settings:commonFormat:interleaved:)`; `:62` `(try? moveItem) != nil`; `:89-95` `createDirectory(attributes:)`, `URLResourceValues.isExcludedFromBackup` on a `var` URL.
- `Screens/PracticeCards.swift:5` — `@ViewBuilder let content: () -> Content` on a stored property; `Screens/PracticeView.swift:32,36,121` — `Binding(get:set:)` built inline for `SquareSwitch`, a `switch` in the view builder, main-actor closures passed as plain `(Drill) -> Bool`.
- `Chassis/SettingsView.swift:46,68-88` — `if let extra { extra }` (an `AnyView` holding a `Section`) inside `Form`; a `switch` over `ProPlan` in a `@ViewBuilder`.
- `Chassis/PaywallView.swift:70,103` — `.onChange(of: entitlements.plan)` (needs `ProPlan: Equatable`), `@ViewBuilder` `plans` with `EmptyView()` in one branch.
- `Voice/TakePlayer.swift:44-46,77,95` — `setCategory(.playback, mode: .default)`, `AVAudioPlayer(contentsOf:)`, `guard let self, …` in a loop, `AVAudioSession.RouteChangeReason(rawValue:)`.
- `Screens/BeforeAfterView.swift:70,109` — `for … in [a, b] where …`; a `let` inside an `if` in a view builder. `Screens/RecordingsSettings.swift:17,21` — `.onAppear` and `.confirmationDialog` on rows inside a `Section`.
- `Voice/Markup.swift:105` — `for index in 1..<n where … { return false }`. `Voice/AdaptivePlan.swift:31` — `calendar.ordinality(of: .day, in: .era, for:)`.

**Not tested, and risks (fourth pass)**
- Nothing was compiled or run. No StoreKit sandbox run: purchase, restore, pass expiry while open, a refunded pass, and whether `Transaction.all` really lists finished non-renewing transactions on a new device after Restore (Apple's documentation says it does).
- The pass end uses the phone's clock: setting the clock back extends a pass, forward ends it early. Accepted for a $4.99 pass; server validation would be the fix.
- If lifetime is bought while monthly is running, Apple keeps charging monthly. The paywall small print and Settings say so; the app cannot cancel it.
- AAC bit rate: whether 40 kbps is accepted for mono at 48 kHz (and at Bluetooth microphone rates) is untested; there are fallbacks, and if every attempt fails the take simply has no recording. File size expected about 150 KB for 30 s.
- `FileProtectionType.complete`: a take that finishes as the phone locks may not get its audio saved. Playback while locked is not possible (not needed).
- Word timing from `SFTranscriptionSegment` is approximate, and partial results may carry none. All `Markup` thresholds are untuned; pauses there come from word gaps and can differ from the pause count in Steadiness (which comes from the sound level). The screen says so.
- The recognised words are now stored in `history.json`, which is in the user's own device backup (the recordings are not). `PRIVACY.md` says this.
- `foryou-…` ids accumulate in `UserDefaults` (four short strings a practised day); never pruned.
- There is no switch to stop recordings being kept; only "Delete all recordings". The adaptive session changes during the day if a new take has a different weakest score (by design: "most recent take").
- Layout unchecked on a device: three plan cards on a small iPhone, the marked-up text at large text sizes, two print cards side by side with play buttons.

## Third pass: "your voice, pressed" (2026-12-03) — not compiled yet
Look, print drawing, voice types and history screen only. Scoring, gating, subscriptions, recorder and review fixes are untouched (`Scoring`, `Envelope`, `Recorder`, `AudioCapture`, `SpeechSession`, `Entitlements`, `SubscriptionText` have no diff; `Analyzer` only gained the `TakeShape` call).

**Fonts: bundled.** Six static TTFs from Google Fonts in `VoiceCoach/Fonts/` with each family's OFL text beside them. PostScript names read with `fc-scan`: `Unbounded-Medium`, `Unbounded-ExtraBold`, `JetBrainsMono-Medium`, `JetBrainsMono-Bold`, `SpaceGrotesk-Regular`, `SpaceGrotesk-SemiBold`. Registered through `UIAppFonts` in `project.yml`; XcodeGen copies non-source files under `sources: [VoiceCoach]` as resources (the three `OFL-*.txt` files ship in the bundle too). All font access goes through `Theme.display(_:)`, `Theme.label(_:)`, `Theme.body(_:)` (`Font.custom(name, size:relativeTo:)`, or `fixedSize:` for artwork). If a font fails to register, `Font.custom` silently falls back to the system font. Space Grotesk has no ● glyph, so dots are drawn as shapes or set in the mono font.

**Theme (`Design/`)**
- `Theme.swift`: two `Palette`s, `Theme.studio` (warm black `#0e0d0b`, cream `#f1e9d8`, amber `#ffb347`) and `Theme.paper` (`#efe7d6`, ink navy `#1c2a4a`), record red `#c8402f` (a lighter/darker `redText` where small red lettering has to pass 4.5:1), plus colours that follow the phone's appearance for plain screens (`Theme.ink`, `.soft`, `.muted`, `.card`, …).
- `Surfaces.swift`: `StudioBackground` (amber radial glow), `PaperBackground` (a 128 px noise image generated once, tiled, 50% opacity, multiply), `PageBackground` (paper by day, studio by night), `Rule`, and `Chrome.apply()` (tab bar and navigation bar lettering through UIKit appearance).
- `Controls.swift`: square `SolidButtonStyle` (`.voicePrimary`) and `OutlineButtonStyle` (`.voiceQuiet`), `SquareSwitch`, `themeCard()`, `capsLabel()`, `LabelText` (Nº 0013, 03 DEC 2026, 00:28). The gradient pills, the purple glow and every old colour name are gone.
- Appearance: nothing is forced globally any more (`UIUserInterfaceStyle` removed). `RootView` asks for dark while the Studio tab or onboarding is showing; the take flow is dark until the result, which then follows the phone (`Theme.systemScheme()`); Prints, Practice, the paywall, settings and drills follow the phone. The record panel is a dark block wherever it sits (drills included).

**The print (`Design/PrintGeometry.swift`, `PrintView.swift`, `RibbonsView.swift`, `StampView.swift`, `Inks.swift`)** — see the mapping below. `VoiceprintView` and `FormingVoiceprint` kept their names with new arguments; `VoiceprintShape`, `VoiceprintPainter` and `VoiceprintData.live` are removed and nothing refers to them.

**Screens**
- Tabs are STUDIO / PRINTS / PRACTICE (`RootView`, with a small `Router` so "PRACTISE" on a result can switch tab). Settings moved behind a SETTINGS link at the top of Practice.
- `StudioView` (pressed-1): the line is the latest take's pitch contour (a fixed sample before the first take), drifting unless Reduce Motion is on.
- `RecordPanel` (pressed-2): label lettering, live ribbons with a cursor, the text to read, an amber progress rule, a square record/stop control. The text is in one tone: the recorder exposes no live word timing, so highlighting "the current part" would have been a guess.
- `ResultView` + `ResultParts` (pressed-3): print, red stamp, "YOUR VOICE IS" + type (+ RARE / VERY RARE label), description, ruled score table (SCORE plus each measured sub-score, three to a row; locked ones show "—" and open the paywall), SHARE MY PRINT and PRACTISE, then the unchanged free/Pro content (blurbs, skip note, tips, "Record another take").
- Transition: `FormingVoiceprint` fades and shrinks the take's ribbons while the rings draw outward ring by ring over 1.2 s; then the stamp drops in with `UIImpactFeedbackGenerator(style: .light)`. Reduce Motion: finished print and stamp at once (the tap still fires). Opening a saved take: no animation, no tap.
- Share: `SharePrintView` previews the 1080×1920 card with a DAY PRINT / NIGHT PRINT switch (starts on the finish of the screen you came from), then renders `ScoreCardView` through `ImageRenderer`. The card carries the print, stamp, type, description, score and app name. No date, take number or name.
- `PrintsView` + `PrintCard` (pressed-4): paper cards on the wall, newest first, latest 30, each opening that take's result. Pro only, as history was before; free users see their latest print and the same "part of Pro" message. Headline from real data only: "N days." (different calendar days with a take; shown from 2) and "+N points." (latest score minus first score; shown from 2 takes, also when it is negative or level). Nothing is shown otherwise. The Swift Charts line chart is gone.
- Onboarding and paywall restyled. Paywall: every subscription line is still there, now in the surface's strongest text colour. Onboarding copy no longer promises "a clear, confident voice".

**History file** (`Voice/HistoryStore.swift`): each entry now also saves `take` = voice type name, print data, measurements and skip note (about 2–3 KB a take; words and audio came in the fourth pass). Entries from before decode with `take == nil` and show as a card without a print ("NO PRINT KEPT", not tappable); an unreadable `take` is dropped without losing the entry. Type names are stored as text and read through `VoiceType.init(saved:)`: unknown → Diplomat, `whisper` → Velvet, `dragon` → Kraken.

**Icon**: `python3 tools/make_icon.py icon VoiceCoach/Assets.xcassets/AppIcon.appiconset/icon-1024.png` (navy rings on paper, 1024×1024 RGB, no text). `… preview out.png` draws six made-up voices day and night; the last run is `design/print-preview-port.png`. The script is a line-for-line port of `PrintGeometry` and is the only run the drawing maths has had. Accent colour asset: navy by day, amber by night.

**Not done / to check**
- Nothing here has been compiled or run. No real recording has been drawn: the mapping constants are guesses made on synthetic contours.
- The stamp has no rough/inked edge (the mockup uses an SVG displacement filter); paper grain is a simple speckle, not fractal noise.
- The tab bar has no "●" before the active tab; it is tinted and bold instead.
- Rare-type thresholds and inks are drafts; names are the owner's drafts.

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

**Voiceprint restyle (job 2)**: replaced by the third pass above. What survives from it: the `Design/` folder, `Voice/VoiceprintData.swift`, `Voice/VoiceType.swift`, and `Chassis/` taking its look from `Design/` (the welcome-page artwork is still passed in by `RootView` as `OnboardingView(hero:)`).

## The print: how the data maps to the picture
`VoiceprintData.make` (pure; called once by `Analyzer.analyze`, saved with the take) → `PrintGeometry.layout(for:)` → `PrintPainter`. Same take, same lines. Formula per point, from `design/make5.js`: radius = hole + f·0.62 + outline·amplitude·f·(0.35 + 0.65·f) + ripple·sin(20 waves + ring·0.9)·f, where f is the ring's place from centre (0) to edge (1) and lengths are shares of a base radius.
| What you see | Driven by | Numbers |
|---|---|---|
| Outline (the same on every ring, growing outward) | **Pitch contour** from first to last speech sound: semitones from the speaker's median, octave slips (> 9 st) dropped, unvoiced gaps filled in a straight line, scaled by 2 × its own spread, averaged to 180 points, wrapped once round the circle clockwise from the top (the last 1/12 is eased into the start so the line closes). Loudness is used if there is too little pitch. | — |
| How far it pushes in and out | **Pitch movement**: `movement` = pitch spread 0.5 st → 0, 4.5 st → 1 | amplitude 0.15 … 1.0 |
| Number of lobes | **Pace**: 2 lobes at ≤ 90 wpm, +1 per 15 wpm, 10 from 210 (no word count: one per phrase, 3–8). Anything narrower than a lobe is smoothed into the broad shape (0.36) and the finer movement is laid back over it (0.17). | 2 … 10 |
| Breaks in the outer rings | **Pauses** ≥ 0.3 s, at the angle where each happened (the 10 longest). Longer pauses cut deeper: 0.3 s breaks the outer quarter, ≥ 1.5 s the outer three quarters. | min. width 1.2% of the circle |
| Line weight, ring count, centre hole | **Loudness**: level of the loud frames, −50 dBFS → 0, −15 dBFS → 1. Depends on distance to the microphone. | 12 … 28 rings; hole 0.20 … 0.12 |
| Bands of tight and loose rings | **Loudness swings**: second-to-second spread 2 dB → 0, 8 dB → 1 | f + swing·sin(5πf)/5 |
| Smooth or rippled lines | **Steadiness** score | ripple 0.004 (100) … 0.034 (0) |
- Quiet prints sit inside the frame; wide ones are scaled so their furthest line just fits.
- Ink (`Design/Inks.swift`): one per type. Day = the ink at 93% on paper. Night = the type's light colour, brightening towards the edge, with a soft shadow of the same colour as the glow. Very rare types run from one ink at the centre to a second at the edge.
- Ribbons (`RibbonsView`, port of `ribbons()` in `make4.js`): 22 lines following the live microphone level (the only live signal the recorder publishes; there is no live pitch), drawn up to the elapsed share of the width.
- Stored values are rounded to 3 decimals so a saved take redraws exactly.

## Voice types (`Voice/VoiceType.swift`, `VoiceTypeRules.swift`, `VoiceTypeCopy.swift`)
Sixteen types. Very rare rules are checked first, then rare, then common; first fit wins. A skipped measurement never satisfies a rule. Every threshold is a named constant in `VoiceTypeRules.swift`. **All untuned.**
| # | Type (tier) | Rule |
|---|---|---|
| 1 | The Siren (very rare) | pitch spread ≥ 3.5 st, Steadiness ≥ 85, 0 filler words counted |
| 2 | The Oracle (very rare) | ≤ 110 wpm, ≥ 25% of the take in pauses, 0 filler words, Clarity ≥ 90 |
| 3 | The Kraken (very rare) | last third ≥ 10 dB louder than the first third, and mean pitch ≥ 3 st higher |
| 4 | The Phoenix (very rare) | last third ≥ 6 dB louder, pitch spread ≤ 1.5 st in the first third and ≥ 3.0 st in the last |
| 5 | The Auctioneer (rare) | ≥ 200 wpm with Clarity ≥ 80 |
| 6 | The Metronome (rare) | phrase lengths within 20% (SD ÷ mean) over ≥ 5 phrases, loudness spread ≤ 2 dB |
| 7 | The Rollercoaster (rare) | pitch spread ≥ 4.5 st |
| 8 | The Sphinx (rare) | ≥ 2 pauses of 2 s or more, and ≥ 30% of the take in pauses |
| 9–16 | Firecracker, Storyteller, Spark, Sage, Velvet, Anchor, Navigator, Diplomat (common) | unchanged: ≥ 2.5 st and ≥ 165 wpm · ≥ 2.5 st · ≥ 165 wpm · < 120 wpm with ≥ 15% pauses · < 1.5 st and < 140 wpm · Steadiness ≥ 75 · ≤ 2 fillers/min · everything else |
- The new within-take measurements come from `Voice/TakeShape.swift` (thirds of the speaking span; a third needs 1 s of speech and 0.5 s of pitch to count) and are stored on `Measures`. They feed no score.
- Every rare rule compares the speaker with themselves (semitones from their own median, loudness against their own start), so none needs a naturally deep or high voice. Median pitch still only adds the "low / middle / high in the speaking range" line.
- Tier shows as a small RARE / VERY RARE label on the result and share card. It is a design tier set by these thresholds; no frequency is claimed anywhere.
- A take keeps the type it was given when it was saved, even if thresholds change later.
- Free users see print, type, description, total and one sub-score; the type's growth tip and other sub-scores are Pro (as before).

## What was built
- `project.yml`, `.github/workflows/testflight.yml`, asset catalog (icon 1024×1024 RGB, accent colour), `PrivacyInfo.xcprivacy` — all mirror move-to-reminders.
- `VoiceCoach/Chassis/` (generic, no voice code): `Entitlements`, `SubscriptionText`, `PaywallView`, `OnboardingView`, `Streak`, `ShareCard`, `SettingsView`.
- `VoiceCoach/Voice/`: `Recorder` (+ `AudioCapture`, `SpeechSession`), `PitchTracker` (YIN), `Envelope`, `Analyzer`, `Scoring`, `Tips`, `Plan`/`PlanData`/`Passages`/`PlanProgress`, `DrillPlayerView`/`DrillGuides`, `HistoryStore`.
- `VoiceCoach/Screens/`: `RootView` (onboarding → paywall once → tabs), `StudioView`, `PrintsView` + `PrintCard`, `PracticeView`, `CheckFlowView`, `RecordPanel`, `ResultView` + `ResultParts`, `ScoreCardView` (share card and `SharePrintView`), `ScoreViews`.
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
- Third pass: bracket balance on all 50 Swift files (comments and strings stripped); every type defined once; every `Theme.` / helper reference resolves; no reference left to a removed symbol; every file under 200 lines; `project.yml` parses as YAML; the print maths rendered through the Python port for six made-up voices, day and night (`design/print-preview-port.png`), and for the icon. The Swift itself has not been compiled.

## Third pass: lines most likely to fail compiling
- `Voice/HistoryStore.swift:25,48` — hand-written `CodingKeys` plus `init(from:)` in an extension that assigns `let` properties, with `encode(to:)` still synthesised.
- `Screens/RootView.swift:24,36,59` — `Chrome.apply()` (main-actor) from `RootView.init()`; `TabView(selection: $router.tab)` on an `@EnvironmentObject`; `.preferredColorScheme(ColorScheme?)`.
- `Design/Surfaces.swift:23,47,131-152` — `CGImage(width:…intent:)` from a `CGDataProvider`, `Image(decorative:scale:).resizable(resizingMode: .tile)`, `UITabBarItemAppearance` / `titlePositionAdjustment`, `UINavigationBarAppearance`.
- `Design/PrintView.swift:35,48,98,103` — `body` with a `for` loop and an explicit `return`; `.shadow` on a `Canvas`; `TimelineView(.animation)`; `scaleEffect(x:y:)` with `Double`s.
- `Screens/ResultParts.swift:13,43,61` — private nested `Cell` used by private helpers; `ForEach(0..<3, id: \.self)` with `if`/`else` inside an `HStack`.
- `Screens/PrintsView.swift:83`, `Chassis/OnboardingView.swift:138` — `ForEach(Array(x.enumerated()), id: …) { index, item in`.
- `Design/Controls.swift:7,30,59-63` — `@Environment(\.colorScheme)` inside a `ButtonStyle`; generic `SquareSwitch<Option>` with a memberwise init taking `Binding<Option>`; `Screens/ScoreCardView.swift:131` builds that binding inline.
- `Design/Theme.swift:115,143,164` — `Font.custom(_:fixedSize:)`, `UIColor { traits in }`, `UIScreen.main` (deprecated: warning expected) in a `@MainActor` static function.
- `Screens/StudioView.swift:77` — `TimelineView(.animation(minimumInterval:paused:))`. `Screens/CheckFlowView.swift:56,86` — `ProgressView { label }`, `.preferredColorScheme` inside a full-screen cover.
- `Screens/ResultView.swift:90,109` — trailing closure for `onPressed` after defaulted arguments; `UIImpactFeedbackGenerator`. `Screens/PracticeView.swift:49,53` — `.toolbar(.visible, for: .navigationBar)` on a pushed view, view-level `.underline()`.
- `Design/PrintGeometry.swift:139-146`, `Design/RibbonsView.swift:57-63` — arithmetic split into typed steps to keep the type checker quick; if "expression too complex" appears it will be here.
- Still open from the second pass: `Voice/Recorder.swift:71-73`, `Voice/AudioCapture.swift:62-66`, `Chassis/PaywallView.swift` (`onChange(of:initial:_:)`, view-level `.underline()`), `Chassis/OnboardingView.swift:25` (`var hero: AnyView? = nil` between two `let`s), `Chassis/SettingsView.swift` (`.listRowBackground` on a `Section`, `.scrollContentBackground(.hidden)`).

## APIs I am less than fully sure of (first pass; these compiled on CI)
- `Voice/SpeechSession.swift:8,15` — `AVAudioApplication.shared.recordPermission` (cases `.granted/.denied/.undetermined`) and `AVAudioApplication.requestRecordPermission { }` (iOS 17 class method with completion handler). Fallback if it fails: `AVAudioSession.sharedInstance().requestRecordPermission`.
- `Chassis/SubscriptionText.swift:10-16,42-58` — `Product.SubscriptionPeriod.Unit` (`.day/.week/.month/.year`) and `Product.SubscriptionOffer.PaymentMode` (`.freeTrial/.payAsYouGo/.payUpFront`) are compared with `==` rather than `switch`, so it compiles whether they are enums or structs with static members.
- `Chassis/Entitlements.swift:51` — `await subscription.isEligibleForIntroOffer` inside an `if let …, await …` condition (instance async property on `Product.SubscriptionInfo`).
- `Voice/Recorder.swift:41-44` — Combine `.sink` closure in a `@MainActor` init calling a main-actor method synchronously (relies on the closure inheriting main-actor isolation in Swift 5 mode).
- `Voice/Recorder.swift:90` — `guard let self, …` inside a `while` loop in a `[weak self]` task.
- `Voice/AudioCapture.swift:49` — tap block captures a non-Sendable `SFSpeechAudioBufferRecognitionRequest`; a warning at most in Swift 5 mode. `AudioCapture` and `SpeechSession` are deliberately not main-actor types so the tap and recogniser callbacks are never main-actor closures (avoids the Swift 6 runtime isolation crash on audio threads).
- `Chassis/ShareCard.swift:11` — `ImageRenderer.proposedSize = ProposedViewSize(width:height:)`.
- `Voice/DrillGuides.swift:10` — `TimelineView(.periodic(from:by:))` and `context.date`.
- (`Screens/ProgressTab.swift` and its Swift Charts code were removed in the third pass.)
- `Voice/DrillPlayerView.swift:24-25` — switch over an optional enum with `.some(.scored)` patterns that ignore associated values.
- `Screens/PracticeView.swift` `card(_:)` — generic `@ViewBuilder` helper passed straight to `VStack(alignment:spacing:content:)`.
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
- The pressed look is untested on a device: the cost of the wall (up to 30 canvases of 12–28 rings × 360 points, in a lazy grid), the 20-per-second ribbon redraw while recording, the 24-per-second drift on the Studio tab, and the shadow used for the night glow.
- Appearance switching is the part most likely to misbehave: the window is asked for dark while the Studio tab is selected and released on the other tabs, and the take flow switches from dark to the phone's setting when the result appears. If the result comes up dark on a light phone, look at `CheckFlowView.swift:86` and `Theme.systemScheme()`.
- Tab bar: text-only items moved up 12 points through `UITabBarItemAppearance`; the offset and the bundled mono font in the bar need a look on a real phone (and on the newest iOS tab bar style).
- Contrast (computed): cream, soft and muted text are ≥ 5:1 on the studio black; ink, soft and muted are ≥ 4.6:1 on paper; small red lettering uses `redText` (≥ 5:1 on both). The lightest inks on paper (Oracle gold 3.6:1, Diplomat ochre 4.1:1, Spark and Siren 4.2:1) are only used for the large type name and the lines.
- A phone held far away gives a low level and so a thin, sparse print: loudness → weight is the least trustworthy part of the mapping.
- Wide lettering: long names ("The Rollercoaster") rely on `minimumScaleFactor`; check the result title, the stamp and the print cards on a small iPhone and at large text sizes.
- `ImageRenderer` renders the share card outside the app's view tree; every colour on the card is explicit and the finish is passed in. The tiled grain on the 1080-wide card is finer than on screen.
- Analysis of a 30 s take runs off the main thread; expected well under a second in release builds, slower in debug.
- StoreKit needs the three products of the fourth pass in App Store Connect. Until they exist the paywall shows "not available" with a retry, and the app stays free.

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
