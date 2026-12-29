#!/usr/bin/env python3
"""Writes the debug-only test fixtures in VoiceCoach/TestFixtures (Stage 2 of design/test-plan-phase2.md).

- <name>.m4a: a made-up voice (espeak-ng, 16 kHz mono AAC) for the `-fakeMic <name>` switch.
- <name>.json: the words of that file with their times, for `-fakeTranscript <name>`.
- placeholder-ordinary.mp4 / placeholder-villain.mp4: 5-second solid-colour videos (no faces) that
  stand in for The Room's clips when the real ones are not in the build (`-placeholderRoom`).

Needs espeak-ng and ffmpeg. Run from the repository root: python3 scripts/make_test_fixtures.py
The word times are worked out from each phrase's length (espeak-ng gives no word times), spread by
letters, so they are close to the sound but not exact. That is fine: the recogniser's are not exact either.
"""
import json
import os
import struct
import subprocess
import tempfile
import wave

OUT = os.path.join(os.path.dirname(__file__), "..", "VoiceCoach", "TestFixtures")
RATE = 16000
LEAD = 0.6  # silence before the first word

# Each fixture: a list of (phrase, pause after it in seconds).
FIXTURES = {
    "speech-clear": [
        ("Good evening everyone, and thank you all for coming tonight.", 0.5),
        ("I want to tell you a story about the night I almost forgot my speech.", 0.6),
        ("The room was full, the lights were bright, and my notes were nowhere to be found.", 0.5),
        ("So I took a breath, I looked at the faces in front of me, and I began to speak.", 0.8),
    ],
    "speech-ums": [
        ("Good evening um everyone, and uh thank you all for coming tonight.", 0.5),
        ("I want to um tell you a story about uh the night I almost forgot my speech.", 0.6),
        ("The room was um full, the lights were uh bright, and um my notes were gone.", 0.5),
        ("So I uh took a breath, um looked at the faces, and uh I began to speak.", 0.8),
    ],
    "speech-pauses": [
        ("Good evening everyone, and thank you all for coming tonight.", 2.6),
        ("I want to tell you a story about the night I almost forgot my speech.", 2.8),
        ("The room was full, the lights were bright, and my notes were nowhere to be found.", 0.5),
        ("So I took a breath, I looked at the faces in front of me, and I began to speak.", 0.8),
    ],
}


def speak(text, path):
    subprocess.run(["espeak-ng", "-v", "en-us", "-s", "150", "-w", path, text], check=True)


def read_mono(path):
    with wave.open(path) as w:
        assert w.getsampwidth() == 2 and w.getnchannels() == 1
        rate = w.getframerate()
        data = w.readframes(w.getnframes())
    return rate, list(struct.unpack("<%dh" % (len(data) // 2), data))


def trim(samples, threshold=300):
    loud = [i for i, s in enumerate(samples) if abs(s) > threshold]
    return samples[loud[0]:loud[-1] + 1] if loud else []


def build(name, phrases, tmp):
    audio, words, t = [0] * int(LEAD * RATE), [], LEAD
    for index, (phrase, pause) in enumerate(phrases):
        raw = os.path.join(tmp, "p%d.wav" % index)
        speak(phrase, raw)
        rate, samples = read_mono(raw)
        resampled = os.path.join(tmp, "r%d.wav" % index)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", raw, "-ar", str(RATE), resampled], check=True)
        rate, samples = read_mono(resampled)
        samples = trim(samples)
        length = len(samples) / RATE
        tokens = phrase.split()
        weights = [len(token.strip(",.")) + 1.5 for token in tokens]
        total = sum(weights)
        at = t
        for token, weight in zip(tokens, weights):
            span = length * weight / total
            words.append({"text": token.strip(",."), "start": round(at, 3), "duration": round(span * 0.9, 3)})
            at += span
        audio += samples + [0] * int(pause * RATE)
        t += length + pause
    wav = os.path.join(tmp, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(struct.pack("<%dh" % len(audio), *audio))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-c:a", "aac", "-b:a", "48k",
                    "-map_metadata", "-1", "-fflags", "+bitexact", os.path.join(OUT, name + ".m4a")], check=True)
    with open(os.path.join(OUT, name + ".json"), "w") as f:
        json.dump(words, f, indent=1)
        f.write("\n")
    print("%s: %.1f s, %d words" % (name, len(audio) / RATE, len(words)))


def placeholder(name, colour):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "lavfi", "-i", "color=c=%s:s=64x64:r=10:d=5" % colour,
                    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-an", "-map_metadata", "-1",
                    os.path.join(OUT, name + ".mp4")], check=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name, phrases in FIXTURES.items():
            build(name, phrases, tmp)
    placeholder("placeholder-ordinary", "0x3a3f4a")
    placeholder("placeholder-villain", "0x5a1f2a")
