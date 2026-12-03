# Voice Score (VoiceCoach) — working name "Voiceprint"

An iPhone app (SwiftUI, iOS 17+) that records 20 to 30 seconds of speech and draws a voiceprint (generative art made from the pitch and loudness of the take), names a voice type, and gives a Voice Score from 0 to 100 with five sub-scores, plain tips, a 21-day practice plan, a streak and a share card. The app name is not settled: "Voiceprint" is the working name for the new look; the display name in `project.yml` is still "Voice Score".
- Everything is measured on the device. Audio is never saved or uploaded; speech recognition is on-device only.
- Free: voiceprint, voice type, total score with one sub-score, share card, day 1 of the plan. Pro (weekly or yearly subscription): full breakdown, tips, the whole plan, history.
- No third-party dependencies.

Layout: `VoiceCoach/Chassis` is a generic subscription chassis (entitlements, paywall, onboarding, streak, share card, settings) with no voice code, so later apps can copy it (it takes its colours and button styles from `Design/Theme.swift`). `VoiceCoach/Voice` holds recording, pitch tracking, analysis, scoring, tips, the plan and history. `VoiceCoach/Design` holds the "Voiceprint" look (dark indigo theme, button and card styles, the voiceprint drawing). `VoiceCoach/Screens` holds the app screens. `AppConfig.swift` holds the product IDs, links and copy.

Build: XcodeGen (`project.yml`) → TestFlight via the shared ios-pipeline workflow (`.github/workflows/testflight.yml`).
Before shipping: create the two subscriptions in App Store Connect, and make the privacy and support links in `AppConfig.swift` point at the real public repository.

[Privacy policy](PRIVACY.md) · [Store listing](APP_STORE.md) · [Build notes](NOTES.md)
