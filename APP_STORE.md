# App Store listing — Voice Score / Voiceprint (draft)

- **Name options (≤30):** `Voiceprint` (current working name, **not confirmed**; needs an App Store and trademark check) · `Voice Score` (the name still used in the app and in `project.yml`) · `Voice Score: Speak Clearly` · `Clear Voice Coach`. The text below still says "Voice Score"; change it in one go once the name is chosen.
- **Subtitle (≤30):** Speak clearly, sound confident
- **Category:** Education (secondary: Productivity). **Price:** Free, with subscriptions. **Devices:** iPhone.
- **Keywords (≤100):** speaking,speech,public speaking,confidence,filler words,pace,pitch,presentation,coach,practice
- **Privacy:** Data Not Collected. **Privacy URL:** (public PRIVACY.md link). **Terms:** Apple's standard licence agreement (EULA).
- **Subscriptions (one group, "Voice Score Pro"):**
  - `com.sithewok.voicecoach.weekly`: 1 week, $6.99, introductory offer: 3-day free trial.
  - `com.sithewok.voicecoach.yearly`: 1 year, $49.99.

## Description
A clear, confident voice in 5 minutes a day.

Record 20 to 30 seconds of yourself speaking and watch your voiceprint form: a picture drawn from the rise and fall of your own pitch and loudness. You get a voice type (are you a Storyteller, an Anchor, a Spark?) and a Voice Score from 0 to 100, built from five things listeners notice:

• Pace: your words per minute
• Fillers: how often "um", "like" and "you know" slip in
• Expression: how much your pitch moves, so you don't sound flat
• Steadiness: your pauses and how even your loudness is
• Clarity: how easily your words are recognised

Then practise with a 21-day plan of short drills: calm breathing, paced reading, pause practice, pitch glides and articulation lines. Each drill is scored the same way, with a target to aim for. Keep a daily streak and share your voiceprint card when you're proud of it.

Private by design: your voice is measured on your iPhone. Recordings are not saved and never leave the phone. No account, no ads, no tracking.

Free: your voiceprint, your voice type, your Voice Score with one sub-score, the share card and day 1 of the plan.
Voice Score Pro: all five sub-scores and a tip for each weak spot every time, the full 21-day plan, and your score history.

Voice Score is a practice tool. Scores are estimates made on your device, and it does not give medical or speech-therapy advice. Speech scores work in English.

## Subscription terms (end of description)
Voice Score Pro is an auto-renewing subscription: $6.99 per week after a 3-day free trial for new subscribers, or $49.99 per year. Prices may vary by country. Payment is charged to your Apple Account at confirmation of purchase, or when the free trial ends. The subscription renews automatically unless you cancel at least 24 hours before the end of the current period. You can manage or cancel it anytime in Settings > your name > Subscriptions. Privacy Policy: (PRIVACY.md link). Terms of Use (EULA): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/

## Review notes
- No account or sign-in is needed. Complete the four first-run questions, close the paywall with "Not now", then tap "Check my Voice Score" on the Today tab and read the passage aloud for 20 to 30 seconds.
- The microphone is used only while the record button is active. Audio is analysed in memory on the device and is not stored or uploaded. The app makes no network requests other than Apple's StoreKit.
- Speech recognition uses `requiresOnDeviceRecognition`. If on-device recognition is unavailable or the permission is declined, the app still works: it skips the Pace, Fillers and Clarity scores and says so on the result screen.
- The paywall is reachable from Settings > "See Pro options", from the locked chips on a result, and from day 2 of the plan. It shows each product's name, price, length and trial from StoreKit, plus Restore, Terms of Use and Privacy Policy. Restore is also in Settings.
- Free users can record as often as they like and always see the total score and one sub-score.
