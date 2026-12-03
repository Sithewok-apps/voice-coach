# Voice Score (VoiceCoach) — working name "Voiceprint"

An iPhone app (SwiftUI, iOS 17+) that records a 20 to 30 second take of your speech and presses it into a print: concentric ink lines drawn from the pitch, pace, pauses and loudness of that take. It names a voice type (16 types in three tiers) and gives a Voice Score from 0 to 100 with five sub-scores, plain tips, a 21-day practice plan, a streak, a wall of your prints and a share card (day or night finish). The look is "your voice, pressed": a dark recording studio, warm paper, navy ink and record red (`design/`). The app name is not settled; the display name in `project.yml` is still "Voice Score".
- Everything is measured on the device. Audio is never saved or uploaded; speech recognition is on-device only.
- Free: print, voice type, total score with one sub-score, share card, day 1 of the plan. Pro (weekly or yearly subscription): every sub-score, tips, the whole plan, the wall of prints.
- No third-party code. Three bundled fonts under the SIL Open Font License (Unbounded, JetBrains Mono, Space Grotesk) in `VoiceCoach/Fonts/`, each with its licence text.

Layout: `VoiceCoach/Chassis` is a generic subscription chassis (entitlements, paywall, onboarding, streak, share card, settings) with no voice code, so later apps can copy it (it takes its colours, fonts and button styles from `Design/`). `VoiceCoach/Voice` holds recording, pitch tracking, analysis, scoring, voice types, tips, the plan and history. `VoiceCoach/Design` holds the look: `Theme` (palettes and the three font helpers), surfaces, controls, inks, and the print drawing (`PrintGeometry`, `PrintView`, `RibbonsView`, `StampView`). `VoiceCoach/Screens` holds the tabs (Studio, Prints, Practice), the take flow and the result. `AppConfig.swift` holds the product IDs, links and copy. `tools/make_icon.py` redraws the app icon and a preview sheet of prints from the same maths.

Build: XcodeGen (`project.yml`) → TestFlight via the shared ios-pipeline workflow (`.github/workflows/testflight.yml`).
Before shipping: create the two subscriptions in App Store Connect, and make the privacy and support links in `AppConfig.swift` point at the real public repository.

[Privacy policy](PRIVACY.md) · [Store listing](APP_STORE.md) · [Build notes](NOTES.md)
