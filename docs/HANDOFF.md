# Stage Fright — handoff (written 2026-12-04 by the HQ session)

## What this is
An iPhone app (SwiftUI, iOS 17+, XcodeGen, no third-party code) for people nervous about speaking. Name: **Stage Fright**. Tagline: **"Turn nerves into confidence."** Bundle id `com.sithewok.voicecoach`. Everything runs on the phone; nothing is uploaded.
The owner is building a portfolio of apps with AI agents as staff; this session exists so the HQ session can move on to other apps. HQ's own notes live in a private repo you do not have; everything you need is here and in `design/` and `NOTES.md`.

## State of the code
- `main` (b1a69f8 or later): version-1 features, compiling: take recording with on-device transcript, pitch tracking, five sub-scores and a total, ring "prints" drawn from each take, 16 voice types in three rarity tiers, marked-up transcript, adaptive practice, before and after (audio saved on device), Library (190 pieces in `VoiceCoach/Content/collections.json`, sources in `SOURCES.md`), 24 lessons (`lessons.json`), one purchase `com.sithewok.voicecoach.unlock`. Old "pressed" paper-and-ink look.
- 2026-12-03: the builder's work (commit a25c5b0) passed the Compile check first time and was merged to `main`: renamed to Stage Fright, "The Nerve" theme (dark only, Playfair Display bundled, pill buttons), One Take, Surprise Topic, Curveballs with a Composure panel, Mirror (front-camera preview, never recorded). New code: `VoiceCoach/Pressure/`, `Screens/StakesViews.swift`, `ComposurePanel.swift`, `RecordPanelParts.swift`. Compiled only: `Composure.assess` and Mirror alongside the audio engine have never run.
- Loose ends: Prints headline reads "+16 points." where the mockup says "Sixteen points braver." (needs wording for a falling score); the Stage header has no butterfly. The owner's butterfly icon arrived 2026-12-03 (`design/butterfly-icon-owner.png`, 1254 px) and is now the app icon.
- The Room video tool research is in `docs/room-video-tools.md` (recommendation: the already-connected Runway developer account, $10 trial; nothing spent). Owner said YES to the $10 trial on 2026-12-03. Runway terms (updated 2026-10-23, section 4.4) read: Runway claims no ownership of outputs and does not restrict commercial use; it may train on inputs and outputs; "Powered by Runway" is required of apps built on its API (ours only ships pre-made clips; mention to owner if unsure). Balance was 25 credits; the owner must add $10 at dev.runwayml.com before the trial (The Nodder: one portrait, three clips, two models; show the owner before making more). App ID / app record: owner will do it the morning of 2026-12-04.
- Nothing has ever run on a real device. No independent review has covered anything after the very first version. Scoring thresholds, rare-type thresholds and markup thresholds are untuned guesses.

## Next steps, in order
1. DONE 2026-12-03: compile check passed on `wip/stage-fright`, merged to `main`.
2. DONE 2026-12-03: independent review in `docs/review-2026-12-03.md` (15 findings). Fixed: 1, 2, 3, 4, 6, 7, 8 (wording now "Your voice never leaves your phone"), 10, 12, 13; 9 checked (repo is public). Left: 5 (Mirror with the audio engine: test on a device first), 11, 14, 15 (low). Fillers printed in a read-aloud script are no longer counted, but the marked-up transcript still highlights them.
3. TestFlight build for the owner: needs the owner to register App ID `com.sithewok.voicecoach` and create the App Store Connect record named "Stage Fright" (also the real test of name availability; backup name "Speak Anyway"), then push `main` to the `testflight` branch (see `.github/workflows/testflight.yml`; org secrets are already set). Owner tests on an iPhone 18 Pro Max.
4. Then, per the owner's decision that the first public release is fully featured (a few weeks): Tough Crowd, record-your-own crowd, The Room (wall of faces + simulated live chat), voice games. Specs below.
5. Before public release: USPTO check on the name, final butterfly icon from the owner, store screenshots (main iPhone slot is 1206×2622), listing via a "Listing" workflow like the one in Sithewok-apps/year-recap, the owner creates the in-app purchase and submits.

## Owner decisions to respect
- Design bar: beautiful and alluring, never generic. Theme "The Nerve": `design/nerve-*.png`, logo reference `design/owner-logo-reference.png` (the middle one; the owner made it with an AI image tool and will supply a clean icon). Headline font Playfair Display. The butterfly is the logo ONLY; prints keep their varied shapes (the owner called butterfly-shaped prints a horrible idea).
- Honest product worth the money. Promise practice and feedback, not results. No invented statistics. No medical or therapy claims.
- Price: $4.99 once was set when the app was small; the owner prices each app on its merits, so revisit at launch.
- Voice types: `design/voice-types.md` (rare tier: Siren, Oracle, Phoenix, Kraken).
- Tough Crowd: distractions while speaking (crowd murmur, coughs, phone, hecklers) plus a composure measure. The owner will record the lines; shift pitch/formant into several characters; do NOT clone the owner's voice. Headphones/echo cancellation needed so the app doesn't hear itself. Later: users record their own crowd, kept on the device only.
- The Room: a wall of AI-generated fictional faces (needs a paid AI video tool: research tools, cost and licence, then get the owner's OK before spending) that react to live delivery, each with their own temperament, plus a simulated livestream-style chat. Reactions follow real measurements with a short delay. Cast: The Nodder, The Note-taker, The Poker Face, a camera-off tile, The Phone Checker, The Yawner, The Snacker, The Latecomer, The Whisperer, The Eye-roller, The Interrupter, and **Hostilia** (owner's name): the worst, truly hostile, and she runs in reverse: she enjoys it when the speaker fails and sours when they do well. Limits: she attacks the performance, never the person; hostile rooms are opt-in; temperament must not track looks, age, gender or ethnicity. No real strangers, no servers.
- Voice games: Trace (follow a line with pitch), Lane (hold a pace), Beat (pause on marks), Clean take (no fillers), Hold, Punch.

## Things the owner must do (they work from a phone; walk them through one step at a time)
- App ID + App Store Connect record (above). App Store Connect's mobile site hides sections behind the page-title dropdown; screenshots live under "App Previews and Screenshots".
- Send the butterfly icon alone, square, no text, large.
- Record heckler lines when Tough Crowd is built (give them a script).
- Decide on an AI video tool spend for The Room.
