# Review B — The Room + Screens (wip/stage-fright, build 36). Read-only review, no compiler.

Findings, most serious first. Paths relative to /home/user/voice-coach.

## 1. "Bored Hostilia" can never be earned — wrong-result — confidence HIGH
- VoiceCoach/Content/room.json (hostilia entry: reactions = delight, idle, smirk, sour, watch — no "bored");
  VoiceCoach/Room/RoomDirector.swift:243-247 needs `person.has(RoomPerson.bored)`, which reads the manifest, not the bundle.
- design/pending-changes.md:12 says the clip `hostilia-bored.mp4` was made but is "not yet in room.json". It never was.
- Trigger: hostile room with Hostilia, clean take (8 s clean → she plays `sour`, then 16 s clean). Her next pick can never be
  "bored", so `clips` never contains "bored" and Achievements.swift:117 never fires. True even if the clip is injected into RoomClips.
- Fix: re-run scripts/make_room_manifest.py with the clip (script already handles it: hostile list is fixed, "bored" goes into
  reactions only) and include the clip in the next RoomClips zip. Note TrophyStore.swift:174 marks it earned in the demo/sample store,
  so screenshots made from the demo would show an achievement no user can get.

## 2. Room moods and the latecomer's entrance carry over from a dropped take — wrong-result (minor) — confidence HIGH (code), impact low
- VoiceCoach/Room/RoomDirector.swift:266-273 `resetTake()` clears reacted/wonOver/clips/setOffBy but NOT `mood` or `signatureUsed`.
- The same room (same RoomModel) survives a dropped take: background mid-take (RecordPanel.swift:156-164 → recorder.cancel → .idle →
  takeDropped), interruption (.failed), mic changed. The room is only re-cast when the panel is rebuilt (analysing/result or desk id change).
- Trigger: hostile/friendly room, start a take, go silent for ~10 s (most seats turn bored), press Home, come back, record a clean 30 s
  take. RoomCard "How the 12 ordinary faces ended" still counts seats as bored that never reacted in this take; the latecomer never
  makes an entrance in the second take.
- Related (same lines, by design?): within one take `mood` is sticky — a seat that went bored and later just plays idle (its pleased roll
  failed, RoomDirector.swift:205-210) is still reported as bored. The card claims "how they ended".
- Fix: reset `mood = .neutral` and `signatureUsed = false` in `resetTake()`.

## 3. A missing reaction clip is reported as played — wrong-result / weak-spot — confidence MEDIUM (needs a partial clip set)
- RoomModels.swift:106-109 only checks that each person's IDLE clip is in the bundle. RoomPlayback.swift:57-61 / RoomModels.swift:121-123
  silently play idle when the asked-for clip is missing, but RoomDirector.swift:172,225-238 has already recorded it (`clips`, `wonOver`).
- Trigger: a build whose RoomClips zip is older than room.json for one file (e.g. room.json lists `villain-20-beaten` but the zip lacks
  it — clips are injected by hand, see HANDOFF build notes). User sees idle; result card says "Won over", Rogues' Gallery slot is filled,
  a won-over card is made, and ShameCardView.swift:22 thumbnails the idle frame as the "beaten" face.
- Fix: build `reactions` from the manifest filtered by `clipURL != nil` when loading (one place), so the director never asks for a
  clip that isn't there. Also cheap insurance: a build-time/CI check that every room.json reaction has a file (the pack script).

## 4. Release builds will ship without The Room — weak-spot (process) — confidence MEDIUM (shared pipeline not visible)
- Clips are not in git (VoiceCoach/RoomClips holds only README.txt); only the manual unsigned-IPA path injects them
  (scripts/pack_room_ipa.sh). .github/workflows/testflight.yml just calls Sithewok-apps/ios-pipeline; nothing there adds RoomClips.
- Effect in a TestFlight/App Store build: RoomLibrary.isAvailable = false → Friendly/Hostile room vanish from the Audience menu
  (Stakes.swift isOffered), the speech-day "Dress rehearsal" quietly falls back to no audience, and the villain achievements
  (Rogues' Gallery, Redemption Arc, Bored Hostilia, Survived the Nightmare, Silence the Chihuahua, Full House) are unearnable but
  still listed. Nothing crashes; the paid app just lacks its headline feature with no message.
- Fix: decide how clips get into the store build (private repo / LFS / download step in the release workflow) and add a check that
  fails the release build when RoomClips has fewer files than room.json lists.

## 5. Room "offered" but silently not shown when the cast can't be filled — weak-spot — confidence MEDIUM (partial clip set only)
- RoomModels.swift:113 `isAvailable` counts ordinary people with clips (>= 12) BEFORE alternates are removed; RoomDirector.swift:104,127
  removes alternates and returns nil when fewer than 12 remain; RoomPlayback.swift:143 then returns quietly.
- Trigger: a clip set with 12-21 ordinary idles that include alternate pairs (e.g. 12 ordinary incl. nodder-6 + nodder-16).
  User picks "Hostile room", the menu shows it chosen, the screen shows plain ribbons; result has no Room card. No message.
- Fix: compute `isAvailable` with `withoutAlternates` (or try a cast once at load).

## 6. A slow start counts as a "freeze" and sets villains off before the first word — weak-spot / design — confidence MEDIUM
- RoomSignals.swift:87 `lastSpeech = 0`, :128 and :156: at t = 3 s (end of grace) any user who has not yet spoken has silence >= 2 s
  → `.slow` (an audience problem).
- Trigger: hostile room, tap Record, take a breath for ~3.5 s, then read perfectly. Villains with "slow" (Hostilia, Coach, Neighbour,
  Judge, Heckler, Outlaw, Chihuahua) react within 1.5 s (`delay` ≤ longestDelay/2), `reacted = true`, `setOffBy = ["slow"]`; chat posts a
  "slow" line; ordinary seats turn bored. Unless 8 clean seconds follow, the card says "Not won over" and a Hall of Shame card may be made.
  Arguably "reacting to the performance", but it punishes a calm start, which the app elsewhere teaches.
- Fix (if the owner agrees): don't count silence before the first speaking sample (start `lastSpeech` at the first level ≥ speakingLevel,
  or extend grace until first speech, capped at e.g. 6 s).

## 7. Closing during "Drawing your print…" still saves the take and awards trophies — minor — confidence HIGH (code), intent unclear
- CheckFlowView.swift:351-395: the analysis Task keeps running after Close (non-One-Take Close is shown during .analyzing,
  CheckFlowView.swift:117-124 + toolbar 189-192). It adds the take to history, records awards, keeps the audio, marks the streak.
- Trigger: record a take, tap Close while "Drawing your print…" shows. The take appears in Prints and may unlock achievements the
  user never sees announced. If the user closed because the take went badly, that is not what they wanted.
- Fix: decide; either hide Close while analysing, or drop the result when the flow is gone.

## 8. Double-tap Record with a One Take countdown leaves an orphan countdown — guess — confidence LOW
- RecordPanel.swift:403-425: the guard uses `countdownLeft`, which is only set inside the new Task. Two taps handled before that Task
  first runs create two countdown tasks; `countdownTask` keeps only the second. Background (RecordPanel.swift:159) or Close
  (onDisappear 149) cancels only the second; the first wakes and calls `recorder.start` (the double start itself is blocked by
  Recorder.swift:67, so this is only about the orphan). Possible result: a take starting after the user left/backgrounded.
- Hard to hit by finger; I could not show it is reachable. Fix: set `countdownLeft = countdown` (or a `starting` flag) synchronously in begin().

## 9. No recovery when a tile's video fails — guess — confidence LOW
- RoomPlayback.swift:43-66 never looks at `AVPlayerItem.status`/`error` or `AVPlayer.status`, nor media-services-reset. A tile whose item
  fails (corrupt clip, decoder refused under memory pressure, media services reset) can stay frozen or black for the visit; `needsNext`
  can stay false when time stops advancing with one item queued.
- Not shown on a device. Cheap fix: in step(), if `player.currentItem?.status == .failed` or `player.status == .failed`, rebuild that tile's player.

## 10. Load: 12 AVQueuePlayers (up to 24 items preloaded at clip joins) + 12 TimelineViews at 30 fps + live audio engine + speech recognition — weak-spot (guess)
- RoomPlayback.swift:23-41, RoomViews.swift:91. No memory-warning handling. Desk-id changes rebuild the panel (CheckFlowView.swift:345),
  so for a moment both the old and the new 12 players may exist until the old onDisappear runs.
- Only checked on newer hardware per HANDOFF. Worth one real run on the oldest supported iPhone (iOS 17) with a 75 s take, watching for
  black tiles, stutter, or speech recognition dropping.

## Checked and fine
- Villain weights 45/35/10/5/3/2 (RoomDirector.swift:70-73, villainCount correct, sums to 100; prefix() handles fewer villains).
- Alternates list matches room.json ids (all 12-16 alternates present are paired; villain-7/16 and 9/19 share triggers and clips, so
  temperament doesn't change with age). Only one of each pair is cast.
- Villains trigger only on measured delivery problems (quiet/slow/fast/fillers/flat/swings); nothing reads looks/age/gender.
- Hostile room only when chosen in the Audience menu; but the choice is remembered (Stakes.swift Audience.remember/starting), so a
  user who picked Hostile once gets it on every later take until they change it. The speech-day plan step also asks for it.
- Won over: beaten clip after 8 clean s, cleared if set off again; card verdict follows.
- Room report reaches the flow before the recorder's .idle is observed (RecordPanel.swift:465-474) — handled for the no-speech path.
- No clips at all → Room not offered; a saved "hostileRoom" falls back to "No audience". Person without an idle clip is left out.
- Reduce Motion: RoomSway shows the plain tile. App is iPhone-only, portrait-only (project.yml:40,63), so rotation/iPad are compat mode only.
- Results: ScoreTable is first under the date line; "/100" after each mark and VoiceOver "… out of 100" (ResultParts.swift).
- Library and lessons open CheckFlowView → PieceRecordPage directly (CollectionView.swift:32-65, LessonViews.swift:131-151); the old
  PieceView detail is no longer constructed anywhere.
- No purchase/unlock/StoreKit code left in Screens.
- Chat: every problem group has mild lines for the friendly room; chat clears per take.
- Zero-word take: Room card shows the "no words heard" note; analysis failure returns to the record page with a fresh room.

## Not checked
- Anything on a device or simulator (no compiler here): layout at the smallest iPhone with the largest text size (roomChrome is a fixed
  190 pt; at AX sizes the script area may shrink to nothing — not proven), real decoder limits, battery/heat.
- Whether the injected clip set matches room.json for build 36 (clips aren't here).
- Faces themselves (looks vs. temperament balance across roles) — only ids and triggers were checked.
- RoomMotion maths (reviewed earlier per HANDOFF), Trophies/ShameCards logic beyond what the Room feeds it, Recorder/SpeechSession internals.
- Screens skimmed only for navigation and players: PrintsView, BeforeAfterView, MarkedUpView, PracticeView, WarmUpView, QuestionView,
  StageView, RootView, PrintCard, ScoreCardView, MarkupParts. Not line-by-line.
- The shared ios-pipeline TestFlight workflow contents (other repo).
