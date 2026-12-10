# Hall of Shame cards — ideas so far (2026-12-10)

**Status: approved for the next build (2026-12-10).** Default to the tall shape; Tall | Wide switch at share time.

## What the owner has said yes to
- **Hall of Shame cards.** When a take goes badly, a villain "rates" it in their own voice and the app makes a card. Shareable through the normal iOS share sheet only; never posted automatically.
- **Cards collect into an album.** One slot per villain × kind of slip (e.g. Chihuahua × freezes, Clown × flat voice). Rare cards for rare moments (5-villain nightmare room, pause over 10 s, near-perfect take one villain still hated). Best and worst pinned at the front.
- **Every card is unique:** its own serial number (Nº 0042), the real numbers from that take, the date, the villain, a line picked from that villain's set.
- **Voice print as a corner seal** (option 1). The print is the app's existing ring print for that take (`VoiceprintData` / `PrintGeometry`): no audio, no words. Seal is ringed in the villain's colour.
- **Trading-card shape** (2.5 × 3.5 in, 5:7). **Front side only**, no back.
- **Tall or wide is the user's choice** at share time: a "Tall | Wide" switch on the share preview, starts on Tall, remembers the last choice. Same card content either way.
- **Preferred name (optional):** off by default; user types a first name or nickname; card reads e.g. "Sam's take". Stays on the phone; per-share switch to leave it off. Villains still roast the performance, never the person.

## Not chosen
- Option 2 (rings glowing behind the villain photo) — owner preferred the corner seal.
- A literal "voiceprint" (biometric) — never; use the ring print and don't call it a voiceprint on the card.

## Rules that still apply
- No recording, words or user face on any card.
- Villains attack the performance, never the person.

## Example lines used in the mock-ups
| Villain | Stamp | Verdict | Sub-line |
|---|---|---|---|
| Hostilia | HOSTILIA'S FAVOURITE | Rated: delicious. | "Do it again. I want to watch twice." |
| The Chihuahua | GRRR | Worse than the vacuum cleaner. | 4 out of 5 on his scale (doorbell → bath → vacuum → fireworks → the vet). |
| The Clown | HONK HONK | Two honks. Sadder than a popped balloon animal. | Flat voice detected for 41 seconds. |
| The Critic | ★½ | Half a star. Would not attend again. | "Rushed. Breathless. Forgettable." |
| The Coach | PENALTY | Ten laps. Practice is at 6 a.m. | Longest pause: 9 seconds. He timed it. |
| The Grandmother | BLESS YOUR HEART | Oh, sweetheart. Speak up. | Quieter than her knitting needles. |
| The Judge | GUILTY | Guilty of eleven ums. | Sentenced to one more take. |
| The Heckler | HA! | Laughed at the pause. Then the next one. | He laughed for longer than you spoke. |
| The Know-It-All | WELL, ACTUALLY | Actually, he could say it better. | He has notes. Seven pages of them. |

## Mock-ups
Scripts in `design/cards/` (`cards.js` first cards, `prints.js` seal vs glow, `tall.js` trading-card shape; `LAND=1 node tall.js` for wide). Rendered images are not in git (they use Room faces and the repo is public); copies are in the owner's Backblaze bucket under `stage-fright-room/cards/`. Rings in the mock-ups come from made-up numbers.
