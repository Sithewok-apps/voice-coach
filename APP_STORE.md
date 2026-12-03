# App Store listing — Stage Fright (draft)

- **Name (≤30):** `Stage Fright` (12 characters; the display name in `project.yml`). Availability is **not confirmed** until the App Store Connect record is created and a trademark search is done; the owner's backup name is `Speak Anyway`. Inside the app the 0 to 100 number is still called the "Voice Score".
- **Subtitle (≤30):** Turn nerves into confidence. (28 characters)
- **Category:** Education (secondary: Productivity). **Price:** Free, with one in-app purchase. **Devices:** iPhone.
- **Keywords (≤100):** public speaking,speech,nerves,filler words,pace,pitch,presentation,practice,voice,interview
- **Privacy:** Data Not Collected. **Privacy URL:** (public PRIVACY.md link). **Terms:** Apple's standard licence agreement (EULA).
- **In-app purchase (one; create it with exactly this type):**
  - `com.sithewok.voicecoach.unlock`: **non-consumable**, $4.99. Display name "Unlock everything". Turn **Family Sharing** on for it. No subscription group, no other products.

## Description
Turn nerves into confidence.

Stage Fright is a place to practise speaking when it makes you nervous. Step up and record a take of 20 to 30 seconds, reading a short text or talking in your own words. The app measures it on your iPhone and draws it as a print: glowing rings shaped by the pitch, pace, pauses and loudness of that take. No two takes draw quite the same.

Each take gets a voice type (sixteen of them, from The Storyteller to four very rare ones) and a Voice Score from 0 to 100, built from five things listeners notice:

• Pace: your words per minute
• Fillers: how often "um", "like" and "you know" slip in
• Expression: how much your pitch moves
• Steadiness: your pauses and how even your loudness is
• Clarity: how easily your words are recognised

The Library gives you something worth saying: 190 pieces in six collections. Read a classic speech or poem aloud, answer an interview question, give a toast, or work through tongue twisters. Each piece shows its author and year where it has them, and the pieces you have recorded are marked.

Lessons are short reads, 24 of them, on pace, pauses, fillers, expression, clarity, breath, structure and nerves. Each ends with one thing to try and a piece from the Library to try it on.

Then practise with short drills: calm breathing, paced reading, pause practice, pitch glides, emphasis and articulation lines. Each recorded drill is scored the same way, with a target to aim for.

Raise the stakes when you are ready. Four optional settings, all off until you switch them on, and free for everyone:
• One Take: a 3-2-1 countdown, then no cancel and no retake. The take is kept as it comes
• Surprise Topic: a random prompt, ten seconds to prepare, then recording starts by itself
• Curveballs: one to three interruption cards appear mid-take ("Your slides just died. Keep going."). Afterwards a Composure panel compares the four seconds before each card with the four seconds after it and says plainly what happened: held steady, sped up, froze for 2.1 seconds. When there is too little to go on, it says so
• Mirror: see yourself in the front camera while you speak. It is a live preview only; nothing from the camera is recorded or saved

Private by design. Your voice is measured on your iPhone. Recordings stay on the device, are never uploaded, and you can delete them all in Settings. Speech is turned into text on the device only. No account, no ads, no tracking.

Free: record as many takes as you like and get the print, the voice type, the Voice Score with one sub-score, the share card, the four "Raise the stakes" settings with the Composure result for the first curveball of a take, the first three pieces of every Library collection, the first four lessons and day 1 of the Foundations plan.

One price: $4.99 once. Yours forever. No subscription. It unlocks:
• All five sub-scores on every take, with a plain tip for each weak spot
• Your words, marked up: what you said, with filler words highlighted, rushed stretches underlined and pauses shown where they fell
• The whole Library: every piece in every collection
• Every lesson
• Practice that adapts: each day's session is picked to work on the weakest score of your latest take, and tells you why. The 21-day Foundations plan is there too
• Before and after: your first take against your latest, prints side by side, score changes as plain numbers, and both recordings to play back
• The wall of prints: every take you have recorded
• Composure for every curveball card in a take, not only the first

Stage Fright is a practice tool. Scores and Composure results are estimates made on your device; a different text, room or microphone distance changes them, and the app does not promise any result. It does not give medical or speech-therapy advice. Speech scores and the marked-up words work in English, and the Library and lessons are in English.

## Purchase terms (end of description)
The price is in US dollars and may vary by country. Payment is charged to your Apple Account at confirmation of purchase. It is a single payment for a non-consumable purchase: nothing renews and there is nothing to cancel. Restore brings it back on any iPhone signed in to the same Apple Account, and it can be shared through Family Sharing. Privacy Policy: (PRIVACY.md link). Terms of Use (EULA): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/

Before submitting, check the two counts in the description (190 pieces in six collections, 24 lessons) against `VoiceCoach/Content/collections.json` and `lessons.json`, and that Family Sharing really is on for the product; if it is not, delete the Family Sharing sentence.

## Screenshots ("The Nerve" look, see `design/nerve-*.png`; take them from a real device once it runs)
1. Stage: the living line, "Turn nerves into confidence." and "Step up".
2. Recording: ribbons, the text to read, the round stop control (one with a curveball card showing).
3. The glowing print with the voice type in italic serif and the score cards.
4. The Composure panel.
5. The Library, and a piece with its author and year and "Record a take".
6. Your words, marked up.
7. Before and after: two prints side by side with the changes.
8. The wall of prints.
No device frames, no claims in the captions beyond what the screen shows.

## Review notes
- No account or sign-in is needed. Complete the four first-run questions, close the unlock page with "Not now", then tap "Step up" on the Stage tab and read the passage aloud for 20 to 30 seconds.
- The microphone is used only while the record control is active. Audio is analysed on the device. Each take is also saved on the device as a small AAC file (first take and latest 30) so the user can play it back in "Before and after"; it is never uploaded, is excluded from backups, and can be deleted in Practice > Settings > "Delete all recordings". The app makes no network requests other than Apple's StoreKit.
- The camera is used only by the optional Mirror setting (Stage tab > Raise the stakes > Mirror, off by default). It shows a live front-camera preview behind the recording ribbons during a take. The capture session has a video input and no outputs: no photo, video or frame is recorded, stored or transmitted. If camera access is declined the app says so and records the take without the preview.
- One Take (also optional) hides the Close button from the start of the take until its result; this is the point of the setting and it is explained on the switch. The take is at most 30 seconds.
- Speech recognition uses `requiresOnDeviceRecognition`. If on-device recognition is unavailable or the permission is declined, the app still works: it skips the Pace, Fillers and Clarity scores and the marked-up words, and says so.
- There is one in-app purchase, a non-consumable (`com.sithewok.voicecoach.unlock`). The unlock page is reachable from Practice > Settings > "Unlock everything", from the locked scores on a result, from "Your words, marked up", from "Before and after" on the Prints tab, from the locked cards of the Composure panel, from a locked piece in the Library and from a locked lesson or session on the Practice tab. It shows the product's name and price from StoreKit, "Restore purchase", Terms of Use and Privacy Policy. Restore is also in Settings.
- The Library's quoted texts were chosen as public domain in the United States (first published before 1929); `VoiceCoach/Content/SOURCES.md` in the repository lists the source of each. Prompts, tongue twisters without a named source and all lessons were written for this app.
- Free users can record as often as they like and always see the print, the voice type, the total score and one sub-score, and can share. The first three pieces of each Library collection and the first four lessons are free.
