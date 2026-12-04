# Build notes — Stage Fright (bundle id and target still `voicecoach` / `VoiceCoach`)

Written on Linux with **no Swift compiler**. `main` compiled on CI before this pass. The sixth pass below has **not** been compiled or run on a device.

## Sixth pass: "Stage Fright", The Nerve theme, Raise the stakes (2026-12-03) — not compiled yet

**Name.** Display name `Stage Fright` (`project.yml`, `AppConfig.appName`), tagline "Turn nerves into confidence." (`AppConfig.tagline`, the Stage headline, the onboarding title). Bundle id `com.sithewok.voicecoach`, product id `com.sithewok.voicecoach.unlock`, target and scheme `VoiceCoach` are unchanged. `.github/workflows/testflight.yml` still passes `app_name: Voice Score`: change it when the App Store Connect record exists under its final name. The 0–100 number is still called the "Voice Score" in the app.

**Fonts: Playfair Display is bundled.** Three static TTFs fetched from Google Fonts (fonts.gstatic.com, v40) with the OFL text from google/fonts: `PlayfairDisplay-SemiBold.ttf` (600), `PlayfairDisplay-Bold.ttf` (700), `PlayfairDisplay-BoldItalic.ttf` (700 italic), `OFL-PlayfairDisplay.txt`. PostScript names read with `fc-scan`: `PlayfairDisplay-SemiBold`, `PlayfairDisplay-Bold`, `PlayfairDisplay-BoldItalic`. Registered in `UIAppFonts`. The Unbounded files, licence and registration are removed. No `.serif` fallback was needed; if a font is missing at run time `Font.custom` falls back to the system font. All access is still through `Theme.display(_:relativeTo:heavy:italic:fixed:)`, `Theme.label`, `Theme.body`.

**Theme (`Design/`)**
- Dark only: `UIUserInterfaceStyle: Dark` in `project.yml` plus `.preferredColorScheme(.dark)` in `RootView`. `Theme.paper`, `Theme.palette(for:)`, the appearance-following colours, `PaperBackground`, `PageBackground`, `PrintFinish` (day/night), the share card's finish switch, `Theme.systemScheme()` and `StampView.swift` are gone.
- `Theme.swift`: one `Palette`, `Theme.nerve` (ground `#0b0918`, text `#f4efe6`, muted `#a59fc0`, hairline `#27223f`, violet `#8f6bff`, pink `#ff8fd6`), `Theme.glow` `#2b1a66`, `Theme.gradient` (violet → pink), `Theme.mix`. `Surfaces.swift`: `StageBackground` / `.stageBackground(glow:centerY:)`, `Rule`, `Chrome`. `Controls.swift`: pill `SolidButtonStyle` (gradient, dark text) and `OutlineButtonStyle` (violet outline), `PillSwitch` (was `SquareSwitch`), rounded `themeCard()` (radius `ThemeCard.radius` = 20).
- Prints: `PrintGeometry` is untouched (same rings, same take → shape mapping). `VoiceprintView(data:ink:progress:)` strokes each ring in `ink.color(at:)` with a glow. Every type's colour pair is in `Design/Inks.swift` only (`Ink(core:edge:)`): common types one hue each, rare types metallic, very rare two-tone.
- The red stamp is gone: the result, the share card and `PrintCard` show the type in bold italic Playfair. The light tap now fires when the print finishes drawing (`ResultView.printFormed`).
- Record control is round (`RecordPanel`); score tables are rounded cards (`ResultParts`, `MarkupParts`); the Library's "albums" are `CollectionCard` / `CollectionMark`.
- Wording: tabs STAGE / LIBRARY / PRINTS / PRACTICE (`AppTab.stage`, `StageView`, was `StudioView`); "Step up"; "press/pressed/pressings" replaced by take, record, print, done (`HistoryStore.takenPieces`).
- Icon: **temporary**. `python3 tools/make_icon.py icon VoiceCoach/Assets.xcassets/AppIcon.appiconset/icon-1024.png` draws one glowing violet-to-pink ring print on the indigo ground (1024×1024, RGB, no alpha, no text). **The owner will supply the final butterfly icon**; no butterfly was drawn here. Accent colour asset is now the violet.

**Raise the stakes (`VoiceCoach/Pressure/`, `Screens/StakesViews.swift`, `Screens/ComposurePanel.swift`)**
- `StakesSection` on the STAGE tab (scroll down): four switches saved in `UserDefaults` (`Stakes.Key`), off by default, combinable. `StageView.stepUp()` reads them into a `TakeLaunch` when "Step up" is tapped. They also apply to takes of Library pieces (`PieceView`), except Surprise Topic.
- **One Take**: `RecordPanel(countdown: 3, locked: true)`: 3-2-1 after the tap, then `CheckFlowView.canClose` hides Close until the result. The stop control still ends the take early (that is its end, not a cancel). No "Record another take" on the result. Saved as `HistoryEntry.extras.oneTake`; shown as "One take" on the result and on `PrintCard`.
- **Surprise Topic**: `SurpriseTopic.draw` picks a random `respond` piece (all of them with the purchase, else only `Library.isFree` ones: 9 in this build), `PrepCountdownPage` shows it with a 10 s countdown, then `RecordPanel(autoStart: true)`. With One Take also on, the 10 s serve as the countdown and Close is hidden from the start. The take is saved against the piece.
- **Curveballs**: `Curveballs.cards` (24 lines). `Curveballs.schedule(seed:maxSeconds:)` (pure, seed = the take's number): 1–3 cards, none before 5 s, each shown 3 s and gone before the last 4 s, at least 8 s apart. `RecordPanel` shows `CurveballCard` with a light haptic and a VoiceOver announcement. The cards that had appeared are saved with their times (`TakeExtras.curveballs`).
- **Composure**: `Composure.assess` (pure, documented at the top of `Pressure/Composure.swift`), run once after the analysis and saved (`TakeExtras.composure`). 4 s before against 4 s after; pace from timed words when there are at least 4 words before the card, else pauses and level from 20 ms frame levels; verdicts Held steady / Sped up / Slowed down / Got louder / Went quieter / Paused for N s / Froze for N s / Not enough to go on; recovery time when it can be worked out. `ComposurePanel` shows every card with the purchase, the first card only without it.
- **Mirror**: `Pressure/Mirror.swift`. `AVCaptureSession` with the front wide camera as its only input and **no outputs**, `automaticallyConfiguresApplicationAudioSession = false`, shown through `AVCaptureVideoPreviewLayer` in a `UIViewRepresentable` behind the ribbons. Started when the recorder enters `.starting`, stopped when the take ends or the panel disappears. Permission is asked when the Mirror switch is turned on; if refused, the section and the record panel say so and the take carries on. `NSCameraUsageDescription` added.
- `AudioCapture.start(…haptics:)` calls `setAllowHapticsAndSystemSoundsDuringRecording(true)` only when curveballs are on.
- History: `HistoryEntry.extras` (optional, `try?` decoded, so old files load; not written for ordinary takes).

**Done differently from the brief**
- One Take "kept whatever happened": a take the analyser rejects (too short, no speech) has no scores or print, so there is nothing to keep; the flow says so and closes without a retry. The same if the take is interrupted (call, app sent to the background).
- Curveballs: card times are the recorder's clock; the audio starts a few tens of milliseconds earlier. Not corrected.
- The prints headline stays "+16 points." (plain number) rather than the mockup's "Sixteen points braver."
- No butterfly logo on the Stage header (text only) until the owner's artwork exists.

**Lines most likely to fail compiling (sixth pass)**
- `Screens/CheckFlowView.swift:47-51` — custom `init` assigning `_stage = State(initialValue:)` beside `let` properties; `:132-136` `if canClose { ToolbarItem }` inside `.toolbar`; `:200-203` `await Task.detached { … return Composure.assess(…) }.value` (closure return type inference, capture of `recording`).
- `Screens/RecordPanel.swift:124` — `.onChange(of: activeCard?.time)`; `:190-200` `countdownTask = Task { … }` stored in `@State` as `Task<Void, Never>?`; `:204-215` `switch recorder.phase` with `case .failed, .microphoneDenied`.
- `Pressure/Mirror.swift:37-57` — `queue.async { [self] in … }` with implicit `self`, `session.automaticallyConfiguresApplicationAudioSession`; `:65` `override class var layerClass`; `:29` async `AVCaptureDevice.requestAccess(for:)`.
- `Voice/AudioCapture.swift:39` — `try? session.setAllowHapticsAndSystemSoundsDuringRecording(_:)`.
- `Design/Controls.swift:17,71,89` — `.background(Theme.gradient, in: Capsule())`, `.background(cond ? Color : Color.clear, in: Capsule())`, `Self.radius` in a `ViewModifier`.
- `Pressure/Curveballs.swift:50-55` — nested `func next()` mutating a captured `var`; hex literals with `&*` on `UInt64`.
- `Pressure/Stakes.swift:31-38` — memberwise `Stakes(oneTake:surprise:curveballs:mirror:)` on a struct whose properties all have defaults; `Voice/HistoryStore.swift:65,106` — the new `extras` in the hand-written decoder and the memberwise call.
- `Screens/StageView.swift:78-80`, `Library/PieceView.swift:72-74` — `.fullScreenCover(item:)` with `TakeLaunch`.
- Any `Text(...).foregroundStyle(Theme.gradient)` (`StageView.swift:91`, `PrintsView.swift`, `RecordPanel.swift:141`).

**Not tested, and risks (sixth pass)**
- Nothing was compiled or run. Checked here only: brace balance on every Swift file, each new type defined once, no reference left to a removed symbol or font, every Swift file under 250 lines, `project.yml` parses, the curveball schedule through a Python port (400 seeds: 1–3 cards, all within 5…23 s, ≥ 8 s apart), the icon render.
- `Composure.assess` has had no run at all, in Swift or in a port. Every threshold is a guess.
- Mirror with the audio engine: whether starting a video-only capture session during `.record`/`.measurement` disturbs the engine (an `AVAudioEngineConfigurationChange` would cancel the take) is untested on a device. Camera thermal/battery cost unmeasured.
- Haptics during recording may be picked up faintly by the microphone on curveball takes.
- Layout unchecked on a device: Playfair sizes everywhere (it is narrower than Unbounded, so `Theme.displaySize` went up), the Stage page with the stakes section below the fold, the mirror behind the ribbons on the piece page, curveball cards over an 84 pt desk, four tab titles.
- One Take cannot stop the user force-quitting the app; and VoiceOver users get no audible 3-2-1 beyond the label changing.
- `design/README.md`, `docs/HANDOFF.md` were not edited. Sections below are older passes: where they say Studio, paper, ink by day/night, stamp, Unbounded or "pressed", read the sixth pass instead.

## Fifth pass: one price, the Library, Lessons (2026-12-03) — not compiled yet

**The one product for App Store Connect** (ID in `AppConfig.unlockProductID`)
| Product ID | Type | Price | Notes |
|---|---|---|---|
| `com.sithewok.voicecoach.unlock` | **Non-consumable** | $4.99 | Unlocks everything for good. Turn **Family Sharing** on for it. Suggested display name "Unlock everything" (the paywall prints the name and price it gets from the App Store). |
The week pass, the monthly subscription and the `…lifetime` ID are gone from the code, with every plan row, expiry timer and subscription line. If the old products were ever created in App Store Connect, remove them from sale; no subscription group is needed.

**One price (`Chassis/`)**
- `Entitlements.swift` (rewritten): `init(productID:)`, `product` (nil until loaded), `isPro` = a verified, unrevoked transaction for that ID in `Transaction.currentEntitlements` (this also covers Family Sharing). Kept: `buying` guard against double taps, `restore()` (`AppStore.sync()` then `refresh()`), the three-try product fetch (`loadProduct()`: at once, after 3 s, after 15 s), the `Transaction.updates` listener, the unverified-purchase message, the "waiting for approval" message. `RootView` still refreshes when the app becomes active (refunds, Family Sharing changes).
- `PaywallView.swift` (rewritten): what you get, a price card ("$4.99 once. Yours forever. No subscription." with the price read from the product), "Unlock for $4.99", Restore, Terms, Privacy. A Family Sharing line shows only when `product.isFamilyShareable`. Until the product loads: "Fetching the price…", then a calm note with "Try again". It closes when `isPro` becomes true.
- `SettingsView.swift`: a "Purchase" section (status, "Unlock everything" when free, Restore). No plan rows, no "manage subscription".
- Removed: `Chassis/ProPlan.swift`, `Chassis/SubscriptionText.swift`.
- Wording: "Pro" is no longer shown anywhere. Locked things say "Locked" and the button is "Unlock everything". (`isPro` is still the property name in code.)
- `AppConfig.paywall.benefits` counts the Library's pieces from the bundled file, and only promises "every lesson" when the build carries more lessons than the free four.

**The Library (`VoiceCoach/Library/`, all new)**
- `LibraryModels.swift`: `Piece`, `PieceCollection`, `LibraryFile`, plus `Lossy` and `Flexible` for forgiving decoding (a malformed piece or collection is skipped, the rest load; `year` may be a number or text; `level` is kept within 1…3; an unknown `kind` reads as "read"). `Metric(skill:)` maps "pauses" to Steadiness.
- `Library.swift`: `BundledFile.decode` and `Library` (static, read once from `collections.json`; empty if the file is missing or invalid; `Library.freePerCollection = 3`).
- `LibraryView.swift` (the LIBRARY tab: albums with a drawn sleeve, title, blurb, "40 pieces · 3 pressed"), `CollectionView.swift` (ruled track list: number, title, author and year where present, level, a tick when pressed, a lock when locked), `PieceView.swift` (the text on a card with author, source and year, or the prompt and "How to answer"; "Press a take").
- Taking a piece: `CheckFlowView(piece:)`. `PieceRecordPage` keeps the recording desk at the top (ribbons 84 pt high through the new `RecordPanel.ribbonHeight`) and scrolls the text under it. A `respond` piece shows its prompt (first line of `text`) and guidance (the lines after it). The take is saved with `HistoryEntry.piece` (optional; old takes decode as nil), so the Library shows progress and `PrintCard` shows the piece title on the wall and in Before and after.
- A take is still at most 30 seconds. The longest texts (about 130 words) will not fit; the piece screen says "read as far as the take goes".
- Tabs are now STUDIO / LIBRARY / PRINTS / PRACTICE (`AppTab.library`).
- `project.yml`: the JSON files are bundled by XcodeGen's default rule for non-source files under `sources` (the same rule that bundles the fonts). `Content/*.md` is now excluded from the app.

**Lessons**
- `Library/Lessons.swift`: `Lesson` (`try` is read into `tryIt`), `LessonsFile`, `Lessons` (static, from `lessons.json`; `freeCount = 4`; `suggested(for:read:)`), `LessonMarks` (read lesson ids in `UserDefaults` under `lessonsRead`; created in `VoiceCoachApp`).
- `Library/LessonViews.swift`: `LessonsSection` (on the Practice tab under the session: title, skill, minutes, a ticked box once read, lock from the fifth lesson on), `LessonRow`, `LessonView` (title, summary, paragraphs, "Try it" panel, a button to the lesson's piece). The lesson is marked read when its last line scrolls into view.
- With the purchase, the section starts with one lesson about the weakest sub-score of the latest take ("After your last take · Pace"). Free users do not get it, because it would give away a locked sub-score. Lessons whose skill is not a sub-score ("breath", "structure", "nerves") are never suggested.
- A lesson's piece follows the Library's rule. Today the free lessons 2 and 3 point at `interview-024` and `everyday-010`, which are not among the first three of their collections, so a free reader sees a lock on that button. Either re-point those two lessons or accept it.

**Lines most likely to fail compiling (fifth pass)**
- `Library/LibraryModels.swift:9,16-28,109,145` — `try? Value(from: decoder)` in the generic `Lossy`; generic helpers over `KeyedDecodingContainer<Key>` called as `Flexible.text(container, .id)`; `self.init(…)` (the memberwise initialiser) from an `init(from:)` in an extension.
- `Library/Lessons.swift:38,55` — `try? container.decodeIfPresent([Lossy<String>].self, …)`; the same `self.init`.
- `Chassis/PaywallView.swift:58,129` — `.onChange(of: entitlements.isPro) { }`; `Product.isFamilyShareable`.
- `Chassis/Entitlements.swift:53,65` — `Product.products(for: [wanted])` inside `guard let … try? await`; `for await` over `Transaction.currentEntitlements` with a three-part `guard … else { continue }`.
- `Library/LessonViews.swift:52,112,136,170-178` — `Button(action:) { label }`, `LazyVStack` with a trailing `.onAppear`, `.buttonStyle(.voiceQuiet)` on a `NavigationLink`.
- `Library/CollectionView.swift:33`, `Library/PieceView.swift:38,71-72`, `Library/LibraryView.swift:45` — `.toolbar(.visible / .hidden, for: .navigationBar)` on pushed and root views, a `switch` in a view builder, `.fullScreenCover` on a pushed view.
- `Screens/CheckFlowView.swift:59` — `if let piece { … } else { … }` in a `Group` inside a `switch` case. `Screens/PrintCard.swift:36` — `if let pieceTitle` on a private computed property.
- `Library/Library.swift:26,36` — a `private static let` whose type is a `private` nested struct declared after it.
- `Voice/Markup.swift:14` already has a nested `MarkedTake.Piece`; the new top-level `Piece` does not clash, but inside `MarkedTake` the short name means the nested one.

**Not tested, and risks (fifth pass)**
- Nothing was compiled or run. No StoreKit sandbox run: purchase, Ask to Buy, restore, refund, Family Sharing.
- Whether XcodeGen really copies `collections.json` and `lessons.json` to the bundle root was not run here (it is its documented default, and the loader also looks in a `Content` folder). If the Library tab shows "The shelves are empty" on a device, look there first.
- Layout unchecked on a device: four lettered tabs on a small iPhone, the piece recording page (desk above, text below) on a small screen and at large text sizes, 24 lessons in one card on the Practice tab, long poem lines wrapping.
- "Read to the end" relies on `LazyVStack` building its last row only when it is near the screen; a short lesson is marked read as soon as it opens.
- A piece id that later disappears from `collections.json` simply stops showing a title on the print; the take is unaffected.
- The sections below are older passes. Where they say "Pro", read "unlocked by the purchase"; where they say "the plans", read "the unlock page".

## Fourth pass: marked-up words, adaptive practice, before and after (2026-12-03)

**Pricing**: this pass sold three products with plans and a pass that expired. All of that was replaced in the fifth pass (one non-consumable); see above. The old product IDs must not be created.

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
- `Voice/TakeAudio.swift:104-112` — `[String: Any]` settings with `kAudioFormatMPEG4AAC`, `AVAudioFile(forWriting:settings:commonFormat:interleaved:)`; `:62` `(try? moveItem) != nil`; `:89-95` `createDirectory(attributes:)`, `URLResourceValues.isExcludedFromBackup` on a `var` URL.
- `Screens/PracticeCards.swift:5` — `@ViewBuilder let content: () -> Content` on a stored property; `Screens/PracticeView.swift:32,36,121` — `Binding(get:set:)` built inline for `SquareSwitch`, a `switch` in the view builder, main-actor closures passed as plain `(Drill) -> Bool`.
- `Voice/TakePlayer.swift:44-46,77,95` — `setCategory(.playback, mode: .default)`, `AVAudioPlayer(contentsOf:)`, `guard let self, …` in a loop, `AVAudioSession.RouteChangeReason(rawValue:)`.
- `Screens/BeforeAfterView.swift:70,109` — `for … in [a, b] where …`; a `let` inside an `if` in a view builder. `Screens/RecordingsSettings.swift:17,21` — `.onAppear` and `.confirmationDialog` on rows inside a `Section`.
- `Voice/Markup.swift:105` — `for index in 1..<n where … { return false }`. `Voice/AdaptivePlan.swift:31` — `calendar.ordinality(of: .day, in: .era, for:)`.

**Not tested, and risks (fourth pass)**
- Nothing was compiled or run when this pass was written.
- AAC bit rate: whether 40 kbps is accepted for mono at 48 kHz (and at Bluetooth microphone rates) is untested; there are fallbacks, and if every attempt fails the take simply has no recording. File size expected about 150 KB for 30 s.
- `FileProtectionType.complete`: a take that finishes as the phone locks may not get its audio saved. Playback while locked is not possible (not needed).
- Word timing from `SFTranscriptionSegment` is approximate, and partial results may carry none. All `Markup` thresholds are untuned; pauses there come from word gaps and can differ from the pause count in Steadiness (which comes from the sound level). The screen says so.
- The recognised words are now stored in `history.json`, which is in the user's own device backup (the recordings are not). `PRIVACY.md` says this.
- `foryou-…` ids accumulate in `UserDefaults` (four short strings a practised day); never pruned.
- There is no switch to stop recordings being kept; only "Delete all recordings". The adaptive session changes during the day if a new take has a different weakest score (by design: "most recent take").
- Layout unchecked on a device: the marked-up text at large text sizes, two print cards side by side with play buttons.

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
- `VoiceCoach/Chassis/` (generic, no voice code): `Entitlements`, `PaywallView`, `OnboardingView`, `Streak`, `ShareCard`, `SettingsView`.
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
- (Removed in the fifth pass) `Chassis/SubscriptionText.swift:10-16,42-58` — `Product.SubscriptionPeriod.Unit` (`.day/.week/.month/.year`) and `Product.SubscriptionOffer.PaymentMode` (`.freeTrial/.payAsYouGo/.payUpFront`) are compared with `==` rather than `switch`, so it compiles whether they are enums or structs with static members.
- (Removed in the fifth pass) `Chassis/Entitlements.swift:51` — `await subscription.isEligibleForIntroOffer` inside an `if let …, await …` condition (instance async property on `Product.SubscriptionInfo`).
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
- StoreKit needs the one product of the fifth pass (`com.sithewok.voicecoach.unlock`, non-consumable) in App Store Connect. Until it exists the paywall waits for the price, offers "Try again", and the app stays free.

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
2. `Chassis/Entitlements.swift`, `PaywallView.swift` — StoreKit 2 names for the single non-consumable; Restore and the price wording. (No subscription is sold, so guideline 3.1.2 no longer applies.)
3. `Voice/PitchTracker.swift`, `Envelope.swift` — index bounds in the unsafe-buffer loops.
4. Memberwise initialisers of views used across files (private wrapped properties with defaults are fine; a plain `private var x = …` would make the initialiser private — none found).
5. Copy: `AppConfig.swift`, `Tips.swift`, `Plan.swift`, `APP_STORE.md` for claims (no "deeper voice", no medical claims, no fake urgency).

## The Room, pinned recording layout, several goals (2026-12-04; NOT compiled, NOT run)

Written in the cloud container with no Swift compiler. Nothing below has been compiled or run.

### What was built
- **The Room** (new stake: Off / Friendly / Hostile). A 3 by 4 wall of muted looping video tiles in place of the ribbons while a take is recorded, a one-or-two-line simulated chat under it, and a "The Room" card on the result. Hostile rooms add 1 to 6 villains (weights 45/35/10/5/3/2). The Room replaces the Mirror when both are on.
- **Pinned recording layout** (the Mirror bug): `RecordPanel(pinned: true)` keeps the top panel (ribbons, mirror or wall) at the top and the control with its caption at the bottom; only the text scrolls. The Mirror is now up to square, capped at 40% of the panel height, and holds that height before the take so the text does not jump. Used by the Stage take flow and the Library piece page. Drills keep the old stacked panel.
- **Several goals** in onboarding: `QuizQuestion.allowsMultiple` (first question only), a "Next" button on that page, answers joined with a newline in the same `[String: String]` dictionary (`QuizQuestion.choices(in:)` splits them), summary reads "Your goals: a, b and c". Curly quotes on “um”s and “like”s; "a score from 0 to 100".

### Files
- New: `VoiceCoach/Room/RoomModels.swift` (mode, problems, cast, clip lookup, report), `RoomSignals.swift` (thresholds + live signals, pure), `RoomDirector.swift` (casting + reactions, pure), `RoomChat.swift` (chat lines + handles, pure), `RoomPlayback.swift` (AVQueuePlayer per tile, `RoomModel`), `RoomViews.swift` (wall, chat strip, stake row, result card); `scripts/make_room_manifest.py`; `VoiceCoach/Content/room.json`, `room-chat.json` (both generated); `VoiceCoach/RoomClips/README.txt`.
- Changed: `Screens/RecordPanel.swift`, `Screens/CheckFlowView.swift`, `Library/PieceView.swift` (PieceRecordPage), `Screens/ResultView.swift`, `Screens/StakesViews.swift`, `Pressure/Stakes.swift`, `Voice/Recorder.swift` (`liveWords`), `Voice/SpeechSession.swift` (`latestWords`), `AppConfig.swift`, `Chassis/OnboardingView.swift`, `project.yml`.

### Live signals: what exists while recording
- Level (0...1, about 20 readings a second) and elapsed time: already published by `Recorder`.
- Words: `SpeechSession` already kept the latest partial transcript under its lock; `latestWords` now exposes it and `Recorder.liveWords` hands it on (nil with no recogniser). Partial results' word TIMINGS are not trusted: pace and fillers come from how the word COUNT and filler COUNT grow between once-a-second readings. Filler words printed in the text being read are not counted.
- Not available live: pitch (so "flat" is loudness spread only) and mumbling (the "mumble" chat lines are bundled but never shown).
- Without speech recognition: only quiet, long pause, flat and swings can fire; the result card says so.

### Thresholds (all in `RoomTuning`, `RoomDirector` and `RoomChat`; ALL UNTUNED GUESSES)
speaking level 0.30; quiet = mean speaking level under 0.48 over 4 s; flat = spread under 0.06 over 6 s; swings = spread over 0.20; long pause 2 s; pace over 6 s, slow under 95 wpm, fast over 190 wpm; fillers = 2 in 8 s; 3 s grace at the start; "going well" after 5 clean seconds; villains give in after 8; next clip chosen 1 s before the current one ends; each person needs a problem to last 0 to 3 s (0 to 1.5 for quick roles and villains) before noticing; chat every 3 to 5 s (hostile) or 6 to 10 s (friendly, mild lines and approval only).

### Assumptions
- Clips arrive as a folder reference `VoiceCoach/RoomClips` (`type: folder` in `project.yml`, excluded from the main source group). XcodeGen's handling of the two exclude patterns and the folder entry is unverified. Until the clips are added, `RoomLibrary.isAvailable` is false: the stake is not offered and a saved room is read as Off. The placeholder README.txt is copied into the bundle's RoomClips folder (a few hundred bytes).
- At least 12 ordinary people with an idle clip must be present, or The Room is treated as missing.
- Villain names other than Hostilia ("The Academic", "The Judge" ...) and the one-line reasons are MY PLACEHOLDERS in `scripts/make_room_manifest.py`; the owner has not named villains 2 to 19. `villain-16` and `villain-19` are assumed to be alternates of 7 and 9 (same clip names), so only one of each pair is cast. Ordinary ids 12 to 16 may be older versions of other people; the mapping is not known, so a room could show both.
- "Mild" chat lines for friendly rooms are chosen by delivery tag (calling out, pleading, calming, confused). Nobody has read the 293 lines for tone in a chat setting.
- Villain 12 ("over-acting") uses fast pace or very large loudness swings; "swings" is a sixth internal problem that only he minds.
- "Ended pleased/bored" on the card = an ordinary person's last non-idle reaction. "Won over" = the beaten clip played and nothing set the villain off after it.
- The Room's report is for the take on screen only. Nothing new is saved in history (`TakeExtras` untouched).
- The Room only works in a pinned panel (take flow and Library pieces), not in drills.

### Never run / risks
- Twelve AVQueuePlayers decoding HEVC at once while AVAudioEngine records: untested for dropped frames, heat, or any effect on the recording. Players are muted, never set or activate an audio session, and `allowsExternalPlayback` is off; whether AVPlayer leaves the `.record` session alone in practice needs a device.
- Seamless joins between queued clips, the 1 s lead for queuing, and resuming after the app returns from the background are unverified.
- Space: with the wall on, the text to read gets what is left (a few lines on a 6.1-inch phone; very little on an iPhone SE, where the wall shrinks). The control sits beside its caption in room mode to save height. Needs the owner's eye.
- The pinned layout changes every take screen, room or not: check ordinary takes, One Take countdown, Surprise Topic auto-start, curveball cards and large Dynamic Type sizes.
- Reduce Motion is not consulted for the wall (it is opt-in). VoiceOver: the wall is one labelled element; the chat is hidden from VoiceOver so it is not read over the take.
- Pure types (`RoomSignals`, `RoomDirector`, `RoomChat`) take an injected random generator and are testable, but the project has no test target, so there are no tests.
