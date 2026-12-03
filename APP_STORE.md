# App Store listing — Voice Score / Voiceprint (draft)

- **Name options (≤30):** `Voiceprint` (current working name, **not confirmed**; needs an App Store and trademark check) · `Voice Score` (the name still used in the app and in `project.yml`) · `Voice Score: Speak Clearly` · `Clear Voice Coach`. The text below still says "Voice Score"; change it in one go once the name is chosen.
- **Subtitle (≤30):** Your voice, pressed in ink
- **Category:** Education (secondary: Productivity). **Price:** Free, with in-app purchases. **Devices:** iPhone.
- **Keywords (≤100):** speaking,speech,public speaking,filler words,pace,pitch,presentation,practice,voice,recording
- **Privacy:** Data Not Collected. **Privacy URL:** (public PRIVACY.md link). **Terms:** Apple's standard licence agreement (EULA).
- **In-app purchases (create with exactly these types):**
  - `com.sithewok.voicecoach.weekpass`: **non-renewing subscription**, $4.99. Display name "7-day pass". Pro for 7 days from purchase; the app works out the end date.
  - `com.sithewok.voicecoach.monthly`: **auto-renewable subscription**, 1 month, $9.99, **no introductory offer**. Subscription group "Voice Score Pro". Display name "Monthly".
  - `com.sithewok.voicecoach.lifetime`: **non-consumable**, $49.99. Display name "Lifetime".

## Description
What does your voice look like?

Record a take of 20 to 30 seconds, reading a short text or talking in your own words. Voice Score measures it on your iPhone and presses it into a print: rings of ink drawn from the pitch, pace, pauses and loudness of that take. No two takes print quite the same.

Each take gets a voice type (sixteen of them, from The Storyteller to four very rare ones) and a Voice Score from 0 to 100, built from five things listeners notice:

• Pace: your words per minute
• Fillers: how often "um", "like" and "you know" slip in
• Expression: how much your pitch moves
• Steadiness: your pauses and how even your loudness is
• Clarity: how easily your words are recognised

Then practise with short drills: calm breathing, paced reading, pause practice, pitch glides, emphasis and articulation lines. Each recorded drill is scored the same way, with a target to aim for.

Private by design. Your voice is measured on your iPhone. Recordings stay on the device, are never uploaded, and you can delete them all in Settings. Speech is turned into text on the device only. No account, no ads, no tracking.

Free: record as many takes as you like and get the print, the voice type, the Voice Score with one sub-score, the share card (day or night finish) and day 1 of the Foundations plan.

Voice Score Pro adds:
• All five sub-scores on every take, with a plain tip for each weak spot
• Your words, marked up: what you said, with filler words highlighted, rushed stretches underlined and pauses shown where they fell
• Practice that adapts: each day's session is picked to work on the weakest score of your latest take, and tells you why. The 21-day Foundations plan is there too
• Before and after: your first take against your latest, prints side by side, score changes as plain numbers, and both recordings to play back
• The wall of prints: every take you have pressed

Three ways to get Pro:
• 7-day pass, $4.99. 7 days. Ends automatically. No renewal.
• Monthly, $9.99 a month. Renews every month until you cancel. Cancel anytime in Settings.
• Lifetime, $49.99. One payment. Yours forever.

Voice Score is a practice tool. Scores are estimates made on your device; a different text, room or microphone distance changes them, and the app does not promise any result. It does not give medical or speech-therapy advice. Speech scores and the marked-up words work in English.

## Purchase terms (end of description)
Prices are in US dollars and may vary by country. Payment is charged to your Apple Account at confirmation of purchase. The 7-day pass is a non-renewing purchase: it gives Voice Score Pro for 7 days and then ends by itself. The monthly plan is an auto-renewing subscription at $9.99 per month; it renews automatically unless you cancel at least 24 hours before the end of the current period, and you can manage or cancel it anytime in Settings > your name > Subscriptions. Lifetime is a single payment. There is no free trial. Privacy Policy: (PRIVACY.md link). Terms of Use (EULA): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/

## Screenshots (the "pressed" look; take them from a real device once it runs)
1. Studio (dark): the living line and "What does your voice look like?"
2. Recording: ribbons, the text to read, the square stop control.
3. The print on paper with the red stamp, the voice type and the score table.
4. Your words, marked up.
5. Before and after: two prints side by side with the changes.
6. The wall of prints.
No device frames, no claims in the captions beyond what the screen shows.

## Review notes
- No account or sign-in is needed. Complete the four first-run questions, close the plans page with "Not now", then tap "Record a take" on the Studio tab and read the passage aloud for 20 to 30 seconds.
- The microphone is used only while the record control is active. Audio is analysed on the device. Each take is also saved on the device as a small AAC file (first take and latest 30) so the user can play it back in "Before and after"; it is never uploaded, is excluded from backups, and can be deleted in Practice > Settings > "Delete all recordings". The app makes no network requests other than Apple's StoreKit.
- Speech recognition uses `requiresOnDeviceRecognition`. If on-device recognition is unavailable or the permission is declined, the app still works: it skips the Pace, Fillers and Clarity scores and the marked-up words, and says so.
- The plans page is reachable from Practice > Settings > "See Pro options", from the locked scores on a result, from "Your words, marked up", from "Before and after" on the Prints tab and from the Practice tab. It shows each product's name and price from StoreKit and its terms in full, plus Restore, Terms of Use and Privacy Policy. Restore is also in Settings, where the current plan (and a pass's end date) is shown.
- The 7-day pass is a non-renewing subscription. The app gives Pro for 7 days from the transaction's purchase date and does not offer the pass again while one is running or another plan is owned. Restore brings back a pass that has not ended, on any device signed in to the same Apple Account.
- Free users can record as often as they like and always see the print, the voice type, the total score and one sub-score, and can share.
