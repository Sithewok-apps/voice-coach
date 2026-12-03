# Design direction: "your voice, pressed"

Owner-approved direction (2026-12-03), pending the owner's reaction to these mockups. `make4.js` (Playwright) regenerates them.

- `pressed-1-studio.png`: the first screen. Dark studio, one living line, "What does your voice look like?"
- `pressed-2-recording.png`: recording. The voice draws as glowing ribbons; square stop control ("tap to press").
- `pressed-3-print.png`: the result on paper. Ink rings print, red stamp with the voice type, label-style scores.
- `pressed-4-prints.png`: history as a wall of numbered prints, not charts.

Rules: the art comes from the take's own data; ribbons while speaking → rings when pressed → ink on paper for the result and share card; dark while recording, paper once pressed; wide heavy display lettering plus monospaced label details (Nº, dates, takes); square controls, thin rules, no gradients on buttons; vocabulary: take, press, print, type; no mascots, stock photos, laurel badges or phone mockups.

## How prints differ (`print-range.png`, simulated voices; `make5.js`)
Each measured trait drives one visible property, so different voices give clearly different prints:
- pitch movement (expression) → how far the outline pushes in and out;
- pace and phrase length → how many lobes;
- pauses → breaks in the rings;
- loudness → line weight and how many rings;
- loudness swings → bands of tight and loose rings;
- steadiness → smooth or jittery lines.
The same person reading the same passage should get a recognisably similar print. Not yet tested on real recordings.

## Colour and day/night (`inks-day-night.png`), names (`names.png`); `make6.js`
- Proposal: one ink per voice type (Storyteller navy, Spark vermilion, Anchor green, ...). Day print = ink on paper; night print = the same lines glowing on black. The recording studio is always dark; print screens follow the phone's appearance setting; the share card offers both.
- Name candidates shown as icon + wordmark: Voiceprint, Monoprint, Viva Voce. Not decided; quick US App Store check only, no trademark search.

## Voice types: 16 in three tiers (owner's idea, 2026-12-03)
- **8 common**, **4 semi-rare**, **4 very rare**. Common types cover most voices and must be stable between takes. Rare types trigger only on extreme measurements (easy to detect, so they don't flip).
- Draft semi-rare: The Auctioneer (very fast and still clear), The Metronome (almost perfectly even), The Rollercoaster (huge pitch swings), The Sphinx (very long pauses). Very rare: to be drafted (combinations of extremes).
- Inks: one colour per common type; special inks for rare tiers (for example copper/silver for semi-rare, gold or two-ink for very rare).
- Honesty rule: rarity is a design tier set by thresholds. Nothing leaves the phone, so the app has no population data and must never show invented figures such as "1 in 500".
- All names are drafts for the owner to approve.

## "The Room" concept (`the-room.png`, `make8.js`): being watched
A drawn audience of eyes that reacts to the speaker: eyes look away or droop when delivery goes flat, rushed or filler-heavy, and come back when it improves. Optional front-camera mirror and, later, eye-contact tracking. Concept only; not scheduled before the first test build. Reactions must follow real measurements, with a short delay so they don't flicker.

## Name and scope (owner, 2026-12-04)
The app is to be called **Stage Fright** (availability still to be confirmed: Apple's check when the app record is created, then a trademark search). The first release is to be fully featured (weeks, not days): everything built so far plus One Take, Surprise Topic, curveball cards, Mirror mode, Tough Crowd with the owner's recorded voices, record-your-own crowd, the voice games and The Room (wall of AI faces). Logo directions in `stage-fright-logos.png` (`logo.js`): A spotlight, B curtain, C the shakes. Theme to be reworked for the new name; the owner wants a nice logo and a unique, attractive interface.
