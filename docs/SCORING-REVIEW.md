# Making the Voice Score honest: findings and proposals

December 6, 2026. The owner noticed that background noise, with hardly a word spoken, could score in the 70s and 80s.

## How the score works today

All of it runs on the phone. Nothing goes to a server.

1. **Is there speech?**
   - `Envelope` treats a 20 ms slice as "speech" when it is within 25 dB of the loudest slices. That's *relative* loudness, so a quiet, steady sound counts as speech when nothing louder is present.
   - `Analyzer` then accepts the take if there are at least 8 recognised words **or** 1.5 s of "voiced" sound from the pitch tracker (YIN).
2. **Five parts, each scored 0–100** (`Scoring.swift`):

   | Part | Weight | What it measures | Score rule |
   |---|---|---|---|
   | Pace | 25% | recognised words per minute | full marks at 130–170 |
   | Fillers | 20% | "um", "like", "you know"… per minute | full at ≤1/min, zero at 12/min |
   | Expression | 20% | spread of pitch, in semitones | full at 3.0 |
   | Steadiness | 20% | pause share and long pauses, plus how much loudness jumps | half each |
   | Clarity | 15% | the recogniser's average confidence per word | full at 0.92 |

3. **Total.** When a part can't be measured, the others are re-weighted so the total is still out of 100.

## What we found

I ran the app's own scoring code on the Mac against made-up sounds. The harness is `tools/score-noise/main.swift`.

| Sound fed in | Score |
|---|---|
| Hiss (quiet or loud), door bangs | no score ✅ |
| Fan or fridge hum | **40**, from Steadiness alone |
| Background music (a simple tune) | **72** |
| Humming, no words | **90** |
| A very faint far-off voice | **67** |
| Clear speech with no transcript | 84 |

**Why it happens:**
1. **Pitch is enough to pass the "is there speech?" gate.** Anything tonal counts as voice: music, humming, a TV.
2. **With no words, the total comes from only two parts**, Expression and Steadiness, re-weighted to 100%. Music and humming have plenty of pitch movement, so Expression scores high.
3. **Steadiness gives about 80 to anything continuous.** A sound that never stops counts as "no pauses", which earns 60, and its steady loudness earns 100.
4. **The speech test is relative.** It compares slices with the loudest part of the same take, never with the room's background, so a faint sound counts as much as a close voice.
5. **For the famous pieces, the words are never checked against the text.** Mumbling, skipping lines or reading something else isn't caught.

Honest note: these were synthetic sounds, not the owner's actual take. The owner's 70s–80s most likely came from a background voice, music or humming, or from the recogniser hearing a few stray words. All of those fit the holes above.

## Proposals, in order

### Stage 1: stop scoring things that aren't you speaking (small, safe)
1. **No words, no score.** A total needs real recognised words: at least about 15, and covering most of the speaking time. Without them, show "We couldn't hear enough words to score this take" and no number. *This alone stops humming and music scoring.*
2. **Never total from fewer than three parts, and Pace must be one of them.**
3. **Measure the room first.** Use the quietest 10% of the take as the room's background. Speech must be clearly louder than that, at least 15 dB above. A faint far-off voice then fails.
4. **"No pauses at all" is suspicious, not "rushed".** Real speech always has gaps, so a take with almost none is treated as noise.
5. **Keep the Mac harness as a guard.** Every change has to keep noise, music and humming at "no score".

### Stage 2: measure what matters more accurately
6. **Check the words against the text** for the famous pieces (and for any piece with a script). Line up what was heard with what should have been read, to get:
   - words read correctly, skipped and added;
   - a new "Accuracy" part;
   - a pace measured on the script's real words.
   It also catches reading the wrong thing.
7. **Use Apple's built-in sound classifier.** SoundAnalysis is on-device, free and built into iOS. It labels each second as "speech", "music", "singing", "humming", "TV" and so on. Only the seconds it labels "speech" get scored.
8. **Measure Expression only on speech seconds**, so a song or a hum can't raise it. Ignore octave jumps more strictly.
9. **Replace Clarity.** The recogniser's confidence number is rough. Instead, use how well the heard words match the script, plus how far the voice stands above the room noise.
10. **Pace from syllables per second while talking**, leaving out pauses. This is what speech coaches use, and it's fairer to long words.

### Stage 3: prove it against real people
11. **A test set of real takes.** The owner records about 20 short takes: good, rushed, mumbled, silent, TV in the background, someone talking nearby. A few friends with different voices and accents add more. Each one gets a human score. We tune the numbers until the app agrees with the people, and keep the set as a check for every future change.
12. **Show doubt.** When a take is borderline (noisy room, few words), show the score with a "rough, noisy room" mark, or no score, rather than a confident wrong number.

### Bigger options (owner's call; nothing spent)
- **A better on-device transcriber** such as Whisper. It's more accurate and gives timings for every word, but the app grows by about 40–150 MB and older phones would be slower.
- **A short room check before recording**: "It's a bit noisy here — move somewhere quieter for a fair score."

## My recommendation
Do Stage 1 now: it's small, it stops the cheating, and the harness proves it. Then the script check (6) and the sound classifier (7) from Stage 2, since they add the most accuracy for the effort. Stage 3 needs the owner's own recordings, and it's the only way to know the scores are *right*, not just less wrong.

---

## After four outside reviews (Dec 7, 2026): revised plan

The owner pasted reviews from OpenAI, Grok, Gemini and DeepSeek. Where they agree:
- Stop totalling from whatever parts happen to be present.
- Recogniser confidence is not "clarity", and it punishes accents.
- Steadiness rewards flat, monotone volume and punishes dramatic pauses.
- Pitch alone must never count as speech.
- Checking the words against the script is high value.
- Validate with many different speakers and compare takes in pairs.

**Stage 1 (revised):**
1. **Real words required.** The bar grows with take length, roughly 1 word a second of speech, with at least 6. The words' timings must line up with the detected sound.
2. **A fixed recipe for the total.** No re-weighting. If a required part is missing, show the parts we did measure and no total.
3. **Apple's sound classifier moves into Stage 1** as a gate: speech yes, music, humming and singing no. SoundAnalysis also runs on macOS, so the harness can test it. Check the real label list first.
4. **Take Clarity out of the total.**
5. **Stop punishing good delivery:**
   - Loudness only flags big swings and clipping.
   - A couple of dramatic pauses are free.
   - The slow end of Pace is widened, since famous speeches are read at about 100–120 wpm.
   - One filler in a short take no longer costs about 12 points.
   - Only clear fillers count; "like" and "kind of" are shown, not scored.
6. **Room check:** 2 quiet seconds before recording. This gives a "noisy room" warning, not a hard gate.

**Dropped from Stage 1:**
- "No pauses = noise". It would reject nervous fast talkers, who are exactly this app's users.
- The hard 15 dB cut. It's replaced by the room check.

**Stage 2:**
- Script alignment and an Accuracy part.
- Pace from syllables found in the audio, independent of the recogniser.
- Pitch on speech-only frames, in a 50–500 Hz range, with smoothing.
- Pause types: phrase pause, dramatic pause, freeze.

**Stage 3:** about 15–20 speakers with about 4 takes each. Raters compare takes in pairs, without seeing the app's score. Some speakers are kept aside for the final check. Report the "no score" rate alongside accuracy.

**Rejected or deferred:**
- Speaker verification (DeepSeek): weeks of work plus a model, and a first-vs-last comparison doesn't catch a TV playing the whole time. The app will say it scores what it hears.
- Whisper: not now.
- Finding "um" in the gaps between words (Gemini): later, after real takes show the recogniser drops them.

**To check on a real phone:**
- Does on-device recognition stop near 60 s? Takes go to 75 s. `Analyzer` already notices a cut-short transcript, but this needs a real test.
- Does the recogniser drop "um" and "uh"?
- The OpenAI concern about the pitch window was checked: frames are window + max lag, which is standard YIN. Fine.
