# Brief to paste into other AI models (ChatGPT, Gemini, etc.)

Copy everything below the line.

---

I'm building an iPhone app that coaches public speaking. You record yourself talking, or reading a famous speech aloud, and the app gives you a "Voice Score" out of 100 with tips. I want you to act as a **tough, adversarial reviewer** of how the score is calculated. Tell me where it's wrong, how it can be fooled, where it would be unfair to real people, and what you'd do instead. Be specific and practical.

**Hard constraints**
- Everything must run **on the iPhone**, offline. No audio ever goes to a server, for privacy.
- iOS 17+, Swift. We can use Apple frameworks: AVFoundation, the Speech framework's on-device recogniser (SFSpeechRecognizer with requiresOnDeviceRecognition), SoundAnalysis, Accelerate and Core ML.
- The same recording must always give the same score (deterministic).
- Takes are 8 to 75 seconds long. Users may be in noisy rooms, have accents, or be quiet speakers.
- The app is a low-cost consumer app, so we'd rather show "no score" than a confident wrong score.

**How it works now**
1. *Speech detection:* the audio is cut into 20 ms frames. A frame counts as "speech" if it is within 25 dB of the loud frames (the 95th percentile). This is relative, with no noise-floor comparison. Below -60 dBFS counts as silence. A take is accepted if it has **≥ 8 recognised words OR ≥ 1.5 s of voiced frames** from a YIN pitch tracker (60–400 Hz, aperiodicity threshold 0.15).
2. *Five sub-scores (0–100), all linear ramps:*
   - **Pace (25%):** recognised words ÷ speaking minutes. 100 at 130–170 wpm, 0 at 80 and at 240.
   - **Fillers (20%):** um / uh / like / basically / actually / literally / "you know" / "kind of" / "sort of" per minute. 100 at ≤1/min, 0 at 12/min. Fillers printed in the script aren't counted.
   - **Expression (20%):** standard deviation of pitch in semitones around the median, dropping values more than 9 semitones from the median. 0 at 0.5, 100 at 3.0.
   - **Steadiness (20%):** half pauses, half loudness.
     - Pauses: 100 when 8–25% of the speaking span is pauses (gaps ≥ 0.3 s). With fewer pauses it eases down to 60 at none; with more it falls to 0 at 55%. Each pause ≥ 2 s costs 15 points.
     - Loudness: second-to-second loudness SD, 100 at ≤ 2 dB, 0 at ≥ 8 dB.
   - **Clarity (15%):** the on-device recogniser's average per-word confidence. 0 at 0.55, 100 at 0.92.
3. *Total:* the weighted average of the parts that could be measured. Missing parts are dropped and the rest re-weighted to 100%.
4. For a famous speech, we have the exact text but **don't compare** the transcript with it, apart from not counting fillers that are in the text.

**Problems we've confirmed** (running the real scoring code on test sounds)
- Hiss and door bangs give no score (good).
- A fan or fridge hum scores **40**, from Steadiness alone.
- Background music scores **72**.
- **Humming with no words scores 90.**
- A very faint far-off voice scores **67**.
- Causes:
  - Pitch alone passes the speech gate.
  - With no words, the total comes from just Expression and Steadiness, re-weighted.
  - Continuous sound gets about 80 for Steadiness.
  - Speech detection is relative, not compared with the room's noise.

**Fixes we're planning**
- No total without real words: about 15 or more, covering most of the speaking time. At least three parts, including Pace.
- Estimate the room's noise floor from the quietest 10% of frames, and require speech to be about 15 dB or more above it.
- Treat "no pauses at all" as noise.
- Align the transcript with the script, to get an Accuracy part (words correct, skipped, added) and a pace based on the script.
- Use Apple's SoundAnalysis built-in classifier to keep only frames labelled "speech", dropping music, singing and humming.
- Measure Expression on speech frames only.
- Replace Clarity (raw recogniser confidence) with the match to the script plus signal-to-noise.
- Measure pace as syllables per second of talking time, rather than words per minute.
- Build a test set of real takes with human ratings, and tune against it.
- Show "rough, noisy room" or no score when unsure.

**What I want from you**
1. **Attack it.** List every way a user could get a high score without speaking well, both by accident and on purpose. Then list every way a genuinely good speaker could get an unfairly low score: accents, deep or high voices, children, dramatic slow delivery, poetry, soft speakers, a cheap mic, AirPods.
2. **Critique each metric.** Is it measuring what good speaking actually is? Which thresholds look wrong to you, and what do speech-science or public-speaking research suggest instead? Cite sources if you know them, and say when you're unsure.
3. **Critique our planned fixes.** Which would you drop, change or reorder? What's missing?
4. **Better methods** that still fit the constraints: on-device and deterministic, with an app size that ideally doesn't grow by more than a few MB, unless the gain is big.
5. **How to validate.** How would you prove the score matches what human speaking coaches think, with a small budget and few testers?
6. **Your top 5 changes, ranked** by accuracy gained per unit of effort.

Please be blunt. I'd rather hear what's broken now than after launch.
