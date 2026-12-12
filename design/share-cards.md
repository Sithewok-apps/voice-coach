# Share cards: the app makes its own ads (from HQ, owner approved 2026-12-12)

Owner chose growth route 1 (shareables built into the app) and route 3 (short videos made from them).
Owner wants many, very varied shareables. Price is $4.99 upfront, so every user gets every template.

## Build on what exists
`Chassis/ShareCard.swift` (ImageRenderer + ShareSheet) and `Screens/ScoreCardView.swift` already share one image.
Grow that into a small engine rather than starting over:
- A `ShareTemplate` protocol: input = the finished session (scores, transcript, fillers, heckles shown, topic, characters present);
  output = a 1080x1920 (9:16) image, or later a 10-15 s video (chat replay rendered with AVAssetWriter).
- After a session: a "Share" sheet that swipes through 3-5 templates made from THIS session; the user picks one.
- Every template: readable on mute, small "Stage Fright" end tag + App Store link, Playfair Display + The Nerve palette.
- Privacy: no user audio or face unless the user switches it on. Hecklers attack the performance, never the person.
- Adding a template later = one new file.

## Launch set (4)
1. Roast card (image first, clip later): the 3 worst heckles from this run over the wall of faces.
2. Hostilia's review: a one-star review of the speech, in her voice, generated from the real numbers.
3. Report card: composure, fillers, pace, longest calm stretch (extends today's ScoreCardView).
4. Surprise Topic dare: "I got <topic> with <n> seconds' prep. Your turn." + link.

## After launch (1-2 a week)
Fake headline ("LOCAL PERSON SURVIVES 3 MINUTES OF HOSTILIA") · heckle of the day · crowd mood graph · awards
("Most composed under fire") · day 1 vs day 30 · survived-Hostilia streak badge · curveball dodged ·
heckler trading cards (Hostilia = rare; reuse the card PNGs) · occasion packs (wedding toast, job interview,
class presentation, holiday dinner).

## Rule for the copy
Honest: promise practice and feedback, not results. No invented statistics. Numbers shown are the user's own.
