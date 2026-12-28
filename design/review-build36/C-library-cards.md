# Review C: Library, own speeches, cards, achievements, storage, design
Branch wip/stage-fright @ eb54972 (build 36). Read-only code review; no compiler and no run.

Counts: data-loss 3, wrong-result 4, privacy 2 (both minor, about docs or leftovers), minor 3, weak-spot 3. No crashes found in my area.

---

## 1. DATA-LOSS: any decode failure wipes every trophy, card and serial without a copy
- **Where:** `VoiceCoach/Trophies/TrophyStore.swift:44-48` (load) and `:125-127` (save)
- **What goes wrong:** the whole trophy state is one JSON blob in UserDefaults. If `JSONDecoder().decode(State.self…)` fails, the app quietly starts from `State()`. The next take then calls `save()`, which overwrites the old data. All achievements, the Rogues' Gallery, faces seen, every Hall of Shame and Won Over card and `shamedOn` are lost. `nextSerial` goes back to 1, so serial numbers repeat.
  - This is unlike `HistoryStore` and `OwnSpeechStore`, which decode one entry at a time (`Lossy`) and keep a `.bad-` copy.
  - One unreadable card is enough to lose everything, because `cards` is a strict array of `ShameCard`, and `slip: Slip` and every other field are strict.
- **Trigger:**
  1. A later build adds a `Slip` case (or a new non-optional field on `ShameCard` or `State`) and saves a card that uses it.
  2. The owner or a tester installs an older IPA. Sideloading older IPAs is routine in this project (`build-out/*.ipa`).
  3. The decode fails, and the next take wipes the trophy room.
  - The same happens if a future change makes a field non-optional by mistake.
- **Fix idea:** decode cards with `Lossy`, back up the raw data before overwriting, and never let a failed decode be saved over the old data.
- **Severity:** data-loss. **Confidence:** high that the code does this; a trigger needs a future change or a downgrade.

## 2. DATA-LOSS: after a clock change, history order shifts and the wrong takes' audio gets deleted
- **Where:** `VoiceCoach/Voice/HistoryStore.swift:126` (sort by date on load), `:114-117` (`audioLeavers`), `VoiceCoach/Screens/CheckFlowView.swift:387`
- **What goes wrong:** new entries are added at the end in memory. On every launch, though, the list is re-sorted by `date`. `audioLeavers` keeps "the first take for good" plus the last 30 *by position*. If a take is saved while the phone's clock is set back, it sorts to the front after the next launch.
  - It becomes the take that is "kept for good".
  - The real first take moves to index 1 and becomes a leaver. Its audio is deleted for good at the next take.
- **Trigger:**
  1. Set the clock back (for example a year) and record a take.
  2. Set the clock back to normal and relaunch.
  3. Record another take. `TakeAudio.delete` removes the real first take's .m4a, and "Before and after" loses the first take.
- **Same root cause:** Plot Twist's `earlier.last` and the print Nº (`number(of:)`) also follow date order, not the order takes were recorded.
- **Severity:** data-loss (audio). **Confidence:** medium-high. Unusual, but it is exactly the "change the clock" case.

## 3. DATA-LOSS (guess): one non-finite number in a take stops all later history saves
- **Where:** `VoiceCoach/Voice/HistoryStore.swift:142-144`
- **What goes wrong:** `JSONEncoder` throws on NaN or ±infinity by default, because `nonConformingFloatEncodingStrategy` is not set. The whole `entries` array is re-encoded on every save. So if one entry ever holds a non-finite Double (in `Measures` or `VoiceprintData`), every later save fails. `saveFailed` stays true, and each later take lives in memory only, lost on relaunch.
- **Trigger:** not shown. I looked for one and found the obvious divisions guarded (`Analyzer.swift:73-81`, `Envelope.swift:107`, `Scoring.ramp`). It hangs on scoring code staying NaN-free forever. Cheap insurance: drop or clamp non-finite values before saving, or skip just the bad entry.
- **Severity:** data-loss. **Confidence:** guess.

## 4. WRONG-RESULT: "Silence the Chihuahua" unlocks while the Chihuahua is barking at you
- **Where:** `VoiceCoach/Trophies/Achievements.swift:121`
- **What goes wrong:** the check is only `!clips.contains("growl")`. When the dog is set off, `RoomDirector.villainReaction` (`RoomDirector.swift:221-225`) picks **at random** from his hostile clips: bark, growl or stare. So a take where he barked or stared at every slip still earns "Silence the Chihuahua". The same take can also give a Hall of Shame card *from the Chihuahua* (`reacted && !wonOver`).
- **Trigger:** a Hostile room with villain-17. Make a few slips so he is set off once or twice; about one time in three it is never "growl". Let the take finish.
- **Fix idea:** require `!dog.reacted` (or no hostile clip at all). "Without a single growl" in the detail text could then read "without setting him off".
- **Severity:** wrong-result. **Confidence:** high on the mechanism. That it breaks the owner's intent ("silence" him) is my reading.

## 5. WRONG-RESULT: Bored Hostilia can never be earned in this build
- **Where:** `VoiceCoach/Trophies/Achievements.swift:117`, `VoiceCoach/Room/RoomDirector.swift:241-246`, `VoiceCoach/Content/room.json` (hostilia)
- **What goes wrong:** Hostilia's reactions in `room.json` are `delight, smirk, sour, watch` (and idle), with no `bored`. So `person.has(RoomPerson.bored)` is always false and the clip never plays. Because the achievement is secret, users never see that it can't be had.
- **Trigger:** any take.
- **Note:** already known in HANDOFF (it waits on `hostilia-bored.mp4`). Listed so it isn't forgotten before release: ship the clip, or hide or drop the achievement.
- **Severity:** wrong-result. **Confidence:** certain.

## 6. WRONG-RESULT: Redemption Arc forgets older cards the first time a new card is made after the upgrade
- **Where:** `VoiceCoach/Trophies/TrophyStore.swift:86` vs `:94`
- **What goes wrong:** line 86 correctly falls back to deriving `shamedOn` from the existing cards when it is nil (state saved before the field existed). Line 94 then writes `(next.shamedOn ?? []).union([new])`, which seeds the set with only the new card. From then on, every older card's piece|villain pair is gone, and beating those villains on those pieces never gives Redemption Arc.
- **Trigger:** a trophy state with cards but no `shamedOn` key (an early build-32 save). One new card is made, then you beat an *older* card's villain on its piece: no Redemption Arc.
- **Fix:** seed from the same fallback as line 86.
- **Severity:** wrong-result. **Confidence:** high in the code. Real-world reach is small, only if any installed build saved cards before `shamedOn`.

## 7. WRONG-RESULT (minor): Redemption Arc counts a villain who cracked and then shamed you again in the same take
- **Where:** `VoiceCoach/Trophies/TrophyStore.swift:85-88` with `RoomModels.swift:142-146`
- **What goes wrong:** `cracked(beaten:)` is true once the beaten clip has played, even if the villain was set off afterwards. In that take he also gives you a *new* Hall of Shame card.
- **Trigger:** on a piece where villain X shamed you before:
  1. Talk cleanly until X cracks.
  2. Then um repeatedly.
  - Result: Redemption Arc plus a fresh card from X for the same take.
- **Fix idea:** require `wonOver` (still beaten at the end).
- **Severity:** wrong-result (minor). **Confidence:** high.

## 8. PRIVACY (minor): a deleted own speech's text can live on in `.bad-` copies; a copy is made on every launch after the last speech is deleted
- **Where:** `VoiceCoach/Speeches/OwnSpeeches.swift:84-93`
- **What goes wrong (a):** the condition is `saved.isEmpty && !data.isEmpty`. Deleting your last speech writes `[]` (2 bytes). On every launch after that, `[]` decodes to an empty array and the app makes another `own-speeches.bad-<time>.json`. They pile up, one per launch, never cleaned.
- **What goes wrong (b):** if a copy is ever made of a real file (one bad entry), it holds the full text of every speech, *including ones the user deletes later*. PRIVACY.md:12 says "Deleting a speech … deletes it". The copies are excluded from backup and stay on the phone, but nothing ever removes them.
  - `history.bad-*.json` (`HistoryStore.swift:127-132`) is the same kind of never-cleaned file. It is not excluded from backup and holds the recognised words of own-speech takes.
- **Trigger for (a):** create a speech, delete it, relaunch the app N times: N files.
- **Severity:** privacy (minor) plus unbounded growth (tiny files). **Confidence:** high.

## 9. PRIVACY (docs): PRIVACY.md doesn't mention the card name, cards or achievements
- **Where:** `PRIVACY.md` (no mention of name, card or achievement); `TrophyViews.swift:341-361`
- **What goes wrong:** the preferred name (`@AppStorage("preferredName")`) and all trophies and cards sit in UserDefaults, which goes into iCloud and computer backups. The Settings footer says the name "stays on this iPhone". The code is fine: the name appears only on the rendered card image, is shared only through the share sheet, is off by default, and has a per-share switch. The privacy text needs a line on this before App Store submission.
- **Severity:** privacy (wording). **Confidence:** high.

## 10. MINOR: speech day can move by a day when the phone's time zone changes
- **Where:** `VoiceCoach/Speeches/OwnSpeechViews.swift:298, 347, 407`; `OwnSpeeches.swift:219-221`
- **What goes wrong:** the day is saved as a full `Date` with whatever time of day the picker kept (the default is now + 3 days, same clock time). The countdown uses `startOfDay` in the *current* zone.
- **Trigger:** add a speech at 23:00 with a date, then fly (or set the zone) 2 hours east. That moment is now after midnight on the next day, so the plan says "Tomorrow" when it should say "2 days to go", and the speech day shows a day late.
- **Fix idea:** store year, month and day only (DateComponents), or noon of the day.
- **Confidence:** medium-high.

## 11. MINOR: two cards can both be "Nº 0001"
- **Where:** `TrophyStore.swift:100-104`, `ShameCards.swift:54`, `TrophyViews.swift:317`
- **What goes wrong:** Won Over cards number from 1 on their own. The card sheet's title shows only `card.number`, so a Hall of Shame Nº 0001 and a Won Over Nº 0001 both exist. The card face does say "WON OVER · Nº". This was a deliberate choice in HANDOFF, but it clashes with "every card is unique: its own serial number".
- **Confidence:** certain. Owner's call.

## 12. MINOR: setting the clock back resets the streak (outside my area; noticed while tracing clock changes)
- **Where:** `VoiceCoach/Chassis/Streak.swift:46-55`
- **What goes wrong:** when `daysSinceLast` is negative, the code goes to `count = 1` and saves the past date as `lastDay`. Setting the clock back a day and then forward again wipes the streak.
- **Confidence:** high.

## 13. WEAK-SPOT: history file grows without limit and is rewritten in full, on the main thread, after every take
- **Where:** `HistoryStore.swift:100-110, 135-149`; also every `history.entries.filter` in views (`CollectionView.swift:39`, `OwnSpeechViews.swift:164`, `TrophyViews.swift:260,290`)
- **Size estimate:** each take keeps a 180 + 120 point print plus every recognised word with its times, roughly 10–30 KB of JSON. A 3-minute own-speech take is at the high end.
- **Effect:** after many hundreds of takes, history.json is 10–30 MB. It is decoded at launch (`@StateObject HistoryStore()`) and fully re-encoded on the main actor at each save. Library rows also do an O(pieces × takes) filter on every redraw.
- **Missing pieces:** there is no way to delete takes, and no cap.
- **Trigger:** about 1,000 takes, which is plausible for a daily user over a year. Expect launch and save hitches.
- **Confidence:** medium, from size estimates; not measured.

## 14. WEAK-SPOT: own speech text has no length cap; the script line-up is O(words × heard) and runs inside `body`
- **Where:** `ScriptMarkup.swift:61-77` (DP table of `(n+1)·(m+1)` Int32), called from `MarkedUpView.swift:118` inside the view body
- **What goes wrong:** the body redraws whenever the clip player publishes, so the line-up re-runs on each redraw. The editor accepts any length, and the app itself suggests "rehearse a longer speech in parts" with the whole text pasted.
- **Trigger:** paste a 50,000-word document and record a 3-minute take (about 450 heard words). That is about 22M cells (about 90 MB) per redraw on the main thread. Open "Your words, marked up" and tap a mark to play: the UI stalls or memory spikes.
- **Fix idea:** cap the text (for example 5,000 words) or cache the result.
- **Confidence:** medium. Arithmetic, not measured.

## 15. WEAK-SPOT: history and trophies are saved separately with no link
- **Where:** `CheckFlowView.swift:376-385`
- **Storage full:** `history.add` keeps the take in memory, but the file write fails (`saveFailed`). `trophies.record` still saves a card, achievements and a serial for that take. After a relaunch the take is gone, and the card points at a missing take (it shows no print; the code handles that gracefully).
- **App killed in between:** the take is saved but its card and achievements are never awarded.
- **Severity:** minor and rare. Listed for completeness.

---

## Checked and found OK
- **Cards:**
  - No recording, words, face or piece title on a card; the stats are numbers only.
  - The share sheet gets only the rendered `UIImage`; nothing is posted by itself.
  - The name is off by default (empty), with a per-share switch (default on when a name is set).
  - Tall | Wide is remembered (`@AppStorage("cardShape")`) and starts on Tall.
  - The print seal falls back cleanly when its take is missing.
  - `statCell` has no index crashes.
  - `CardExport` and the demo code are DEBUG-only.
- **Serials** don't repeat in normal use: they are saved in the same blob as the cards.
- **Old saved data:** `wonOver`, `nextWonOverSerial`, `shamedOn`, `RoomVillainResult.clips` and `setOffBy`, `RoomReport.people`, and `TakeExtras` are all optional, so old saves decode. `HistoryEntry` decodes by hand and per entry.
- **Atomic writes:** history.json and own-speeches.json are written with `.atomic`; take audio goes through a `.part` file and a move.
- **Achievement thresholds** match the spec: Um Avalanche ≥30, Statue >15 s (the pause measure doesn't cut off), Auctioneer >220, Whisper Mode (quietest, with ≥3 earlier takes), Plot Twist, 3 a.m. (hour < 5, local), Method Actor (10 takes of a piece), Full House (89 faces), Rogues' Gallery (21 villains, all with a beaten clip in room.json; Hostilia's is `sour`), Starburst/Robot Mode (Expression 0–100, so reachable).
- **Script line-up** can't crash: matches increase in order, so `next..<found` is always a valid range.
- **Library:**
  - 211 piece ids, no duplicates, none starting with `own-`.
  - Pieces open straight to `CheckFlowView`.
  - "Taken N times · latest score" is right.
- **Own speeches:**
  - Save needs a title and 5+ words.
  - Text is trimmed; the file is excluded from backup.
  - Deleting a speech leaves its takes in place (shown without a title).
  - `Pieces.find` uses the same `OwnSpeechStore.shared` that the app puts in the environment.
- **PrintGeometry:** lobes are clamped ≥2, the contour needs ≥2 points, and there are no divide-by-zero paths.

## NOT checked
- Anything at run time: nothing was compiled or run (no Swift here), and no real take.
- `ShameCardView` layout and `NeonSign` text paths beyond scanning for crash risks; `Surfaces`, `Theme`, `Inks`, `Controls`, `RibbonsView` only skimmed.
- `LessonViews`, `Lessons` content and `LibraryView` layout; the VoiceOver wording.
- Scoring and recording code (other reviewers), except where it feeds achievements or storage. Whether wpm or loudness can blow up for odd recordings is not proven.
- `TakeExtras` and `PlanProgress` encoding, `RecordingsSettings`, `ScoreCardView` sharing (the print share), and the Room data in `room-chat.json`.
- iPad share-sheet presentation; how old a build's trophy data could be on the owner's phone (git history is squashed, so I couldn't see which fields build 32 saved).
