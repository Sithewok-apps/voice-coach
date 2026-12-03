# Voice Score (VoiceCoach)

An iPhone app (SwiftUI, iOS 17+) that records 20 to 30 seconds of speech and gives a Voice Score from 0 to 100, with five sub-scores, plain tips, a 21-day practice plan, a streak and a share card.
- Everything is measured on the device. Audio is never saved or uploaded; speech recognition is on-device only.
- Free: total score with one sub-score, share card, day 1 of the plan. Pro (weekly or yearly subscription): full breakdown, tips, the whole plan, history.
- No third-party dependencies.

Layout: `VoiceCoach/Chassis` is a generic subscription chassis (entitlements, paywall, onboarding, streak, share card, settings) with no voice code, so later apps can copy it. `VoiceCoach/Voice` holds recording, pitch tracking, analysis, scoring, tips, the plan and history. `VoiceCoach/Screens` holds the app screens. `AppConfig.swift` holds the product IDs, links and copy.

Build: XcodeGen (`project.yml`) → TestFlight via the shared ios-pipeline workflow (`.github/workflows/testflight.yml`).
Before shipping: create the two subscriptions in App Store Connect, and make the privacy and support links in `AppConfig.swift` point at the real public repository.

[Privacy policy](PRIVACY.md) · [Store listing](APP_STORE.md) · [Build notes](NOTES.md)
