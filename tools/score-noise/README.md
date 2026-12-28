# Scoring harness

Runs the app's real scoring code on test sounds (hiss, hum, music, humming, singing, and speech at different speeds) on the Mac.

```bash
S=$(mktemp -d); cd tools/score-noise
T="Four score and seven years ago our fathers brought forth on this continent a new nation, conceived in liberty, and dedicated to the proposition that all men are created equal. Now we are engaged in a great civil war, testing whether that nation, or any nation so conceived and so dedicated, can long endure."
say -o $S/speech.aiff "$T"; say -r 100 -o $S/slow.aiff "$T"; say -r 250 -o $S/fast.aiff "$T"; say -v "Good News" -o $S/sing.aiff "$T"
say -o $S/pauses.aiff "Four score and seven years ago. [[slnc 2500]] Our fathers brought forth on this continent a new nation. [[slnc 2500]] Conceived in liberty, and dedicated to the proposition [[slnc 2200]] that all men are created equal. Now we are engaged in a great civil war, testing whether that nation can long endure."
V=../../VoiceCoach/Voice
swiftc -O -o $S/run main.swift $V/{Analyzer,Envelope,PitchTracker,Scoring,Models,TakeShape,VoiceprintData,TakeWords,SoundCheck}.swift && $S/run $S
```

Noise, music, humming and singing must all print "no score". The words are simulated: the iPhone recogniser can't run here.
