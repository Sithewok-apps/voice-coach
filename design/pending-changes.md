# Next build: changes the owner approved (handed to the Mac session 2026-12-10)

Build items 1, 2, 4 and 5 first, then 6 and 7. Item 3 is ON HOLD. NOT part of this build (owner still deciding): Game Center leaderboards/rankings, Daily Heckle, ranks, villain notifications, pricing and what is free.
Achievements in item 4 are in-app for now (no Game Center yet). Cards and achievement art: mock-ups and the new clip are in the handover zip `stage-fright-room/handover/NextBuild-cards-achievements.zip`.

1. **Hall of Shame cards** — see `design/hall-of-shame.md`.
2. **Library: skip the detail screen for every piece** (speeches, poems and stories, prompts — owner showed it on "Loved or Feared" and "Hope Is the Thing with Feathers"). Tapping a piece in the Library should open the recording screen (with the picture) straight away. Today `PieceView` sits in between and mostly repeats the text. Move its extras:
   - author, source and year → small line under the title on the recording screen;
   - "Good practice for…" and "Taken N times · latest score" → on the speech's row in the Library list;
   - "How to answer" (prompts) → under the prompt on the recording screen.
4. **Achievements (owner said yes to all of these, 2026-12-10)**, plus **secret achievements** (some hidden until earned):
   - *Beating villains:* **Rogues' Gallery** (make a villain crack → their "beaten" face fills a slot; 20 villains have a `-beaten` clip, Hostilia's `sour` clip stands in for hers); **Redemption Arc** (villain gave you a Hall of Shame card, then you beat that same villain on the same piece); **Bored Hostilia** (a take so clean she gets bored — clip made 2026-12-10: `hostilia-bored.mp4`, eye roll + sigh, no hands; in Backblaze `stage-fright-room/app-clips/`, not yet in room.json; owner approved 2026-12-10); **Survived the Nightmare** (finish a take with 5+ villains without stopping); **Silence the Chihuahua** (whole take, no growl).
   - *Proud of your shame:* **Um Avalanche** (30+ ums in one take); **The Statue** (freeze over 15 s); **The Auctioneer** (over 220 words a minute); **Whisper Mode** (quietest take on record).
   - *Voice print collecting:* **Rare shapes** — **Starburst** (very expressive take) and **Robot Mode** (near-perfect circle from a flat take).
   - *Moments:* **Plot Twist** (worst take ever, then best ever straight after); **3 a.m. Rehearsal** (take after midnight); **Method Actor** (same piece 10 times); **Full House** (seen every Room face at least once).
   - Not chosen yet: piece trophies (owner unsure).
3. **Blinking Stage Fright sign — ON HOLD (owner, 2026-12-10).**
5. **Results screen: scores at the top.** The score tiles (Score, Pace, Fillers, Expression, Steadiness, Clarity) should be visible straight away without scrolling; today they sit below the voice print and the description. Also worth fixing while there: the tiles are 0–100 marks, but "100 FILLERS" and "0 PACE" read like counts (100 ums? zero pace?) — label them so they read as marks (e.g. "Fillers 100/100", or plain words).

**Pricing decision (owner, 2026-12-10):** launch price superseded below; if it doesn't work, restructure later. **DECIDED 2026-12-10: $4.99 to download, no free version (paid upfront), everything included.** Handed to the Mac session. The in-app unlock and purchase screen come out. The price itself is set in App Store Connect when the listing is made.

6. **Practise your own speech (APPROVED for building, handed to the Mac session 2026-12-10, after items 1, 2, 4, 5).** Let users paste or type their own text (wedding toast, work presentation) and rehearse it with any audience, including The Room and villains. Text stays on the phone. Ideas with it: an "I have a speech on Friday" plan (short sessions counting down to the day, villains getting tougher as it nears); longer takes for real speeches (today about 65 s max; real speeches are often 2–5 minutes). Reason: turns the app from a novelty into the thing people use before a real event, which is what brings them back.

7. **"Best in the business" usefulness pack (APPROVED for building, handed to the Mac session 2026-12-10, after item 6).** Goal: a complete "get ready for my real speech" kit, all on the phone. Suggested first push: 6 + 7a + 7c + 7d together.
   - **7a. Marked-up script after every take:** the user's text with problems marked where they happened (ums, rushed sentences, flat stretches, freezes) and good pauses praised.
   - **7b. Hear yourself back:** tap a mark to play those few seconds of the take (recording stays on the phone).
   - **7c. Learn it by heart:** practice mode where the script fades step by step (all words → some words hidden → first word of each line only).
   - **7d. Hit your time:** user sets a target length; gentle pace guide during the take; result like "2:48, on target".
   - **7e. Progress on the same speech:** take 1 vs take 8 (ums, steadiness, time).
   - **7f. Answer questions:** a villain asks a follow-up question about the speech and the user answers on the spot. Uses Apple's on-device AI where the phone supports it (Apple Intelligence); a bonus feature, not core — older phones skip it.
   - **7g. Calm-down warm-up:** 60-second breathing and voice warm-up before a take.

**To do when the Mac is back on (owner, 2026-12-17):** the owner says the Hall of Shame cards are still in the old format (likely in the app build). Ask the Mac session to check every card screen uses the new design (neon "STAGE 🦋 FRIGHT" footer, voice print in a coloured ring — as in the exported ad cards). Also still waiting on its item-by-item status of build 36 and on saving build 36 to GitHub.

**Code review planned (owner, 2026-12-28):** once the Mac session has saved build 36 to GitHub (`wip/stage-fright`), the cloud session runs an independent team review of the app code: bugs, does everything work as intended, weak spots. Plan: split by area (recording + scoring, The Room + villains, Library/own speech/usefulness pack, cards/achievements/storage), each reviewer reports findings with how to reproduce; a second pass checks each finding before it is reported; compile check via the "Compile check" GitHub workflow. Fixes go back to the Mac session; owner sees the findings first.
