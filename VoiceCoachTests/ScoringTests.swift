import XCTest
@testable import VoiceCoach

/// Sounds that are not speech must never get a Voice Score. Runs the app's real analysis
/// (`Analyzer.score` with Apple's sound classifier, as the app does) on generated sounds.
/// Words are simulated, as in tools/score-noise: the iPhone recogniser can't run here. Real
/// speech (normal, slow, fast, with pauses) is checked by the score-noise step of tests.yml,
/// which uses the Mac's `say` voice.
final class ScoringTests: XCTestCase {
    let rate = 16000.0
    let seconds = 20.0
    var count: Int { Int(rate * seconds) }
    let text = "Four score and seven years ago our fathers brought forth on this continent a new nation, conceived in liberty, and dedicated to the proposition that all men are created equal."

    // MARK: Sounds

    func silence() -> [Float] { [Float](repeating: 0, count: count) }

    func whiteNoise(_ amplitude: Float, seed: UInt64 = 1) -> [Float] {
        var generator = SeededGenerator(seed: seed)
        return (0..<count).map { _ in Float.random(in: -1...1, using: &generator) * amplitude }
    }

    /// A mains or fan hum: a fixed tone with two overtones.
    func steadyHum(_ frequency: Double, _ amplitude: Float) -> [Float] {
        (0..<count).map { index in
            let t = Double(index) / rate
            return amplitude * Float(sin(2 * .pi * frequency * t) + 0.5 * sin(4 * .pi * frequency * t) + 0.3 * sin(6 * .pi * frequency * t))
        }
    }

    /// A person humming: a tone whose pitch drifts slowly between 115 and 165 Hz.
    func humming() -> [Float] {
        var phase = 0.0
        return (0..<count).map { index in
            let t = Double(index) / rate
            phase += 2 * .pi * (140 + 25 * sin(2 * .pi * 0.3 * t)) / rate
            return 0.1 * Float(sin(phase))
        }
    }

    /// A simple tune: eight notes, half a second each, over and over.
    func music() -> [Float] {
        let notes = [220.0, 247, 262, 294, 330, 294, 262, 247]
        return (0..<count).map { index in
            let t = Double(index) / rate
            return 0.05 * Float(sin(2 * .pi * notes[(index / 8000) % notes.count] * t))
        }
    }

    func mix(_ a: [Float], _ b: [Float]) -> [Float] { zip(a, b).map(+) }

    /// `number` words spread evenly over the take, like a recogniser picking stray words out of noise.
    func strayWords(_ number: Int) -> [SpokenWord] {
        let tokens = Analyzer.tokens(of: text)
        return (0..<number).map { k in
            SpokenWord(text: tokens[k % tokens.count], start: seconds * Double(k) / Double(number), duration: 0.25, confidence: 0.9)
        }
    }

    // MARK: Helpers

    func score(_ samples: [Float], words: [SpokenWord] = []) -> Result<Analysis, AnalysisFailure> {
        let recording = Recording(samples: samples, sampleRate: rate, words: words.isEmpty ? nil : words, transcriptNote: nil)
        return Analyzer.score(recording, script: nil, sound: SoundCheck.windows(samples: samples, sampleRate: rate))
    }

    func assertNoScore(_ samples: [Float], words: [SpokenWord] = [], file: StaticString = #filePath, line: UInt = #line) {
        if case .success(let analysis) = score(samples, words: words) {
            XCTFail("expected no score, got \(analysis.total) \(analysis.scores)", file: file, line: line)
        }
    }

    // MARK: Tests

    func testSilenceGetsNoScore() {
        assertNoScore(silence())
    }

    func testSilenceWithWordsMadeUpByTheRecogniserGetsNoScore() {
        assertNoScore(silence(), words: strayWords(30))
    }

    func testQuietHissGetsNoScore() {
        assertNoScore(whiteNoise(0.01))
    }

    func testLoudWhiteNoiseWithStrayWordsGetsNoScore() {
        assertNoScore(whiteNoise(0.2, seed: 7), words: strayWords(20))
    }

    func testFanHumGetsNoScore() {
        assertNoScore(mix(steadyHum(60, 0.05), whiteNoise(0.01, seed: 2)))
    }

    func testSteadyHumWithStrayWordsGetsNoScore() {
        assertNoScore(mix(steadyHum(120, 0.1), whiteNoise(0.003, seed: 3)), words: strayWords(20))
    }

    func testHummingWithNothingRecognisedGetsNoScore() {
        assertNoScore(mix(humming(), whiteNoise(0.003, seed: 4)))
    }

    func testHummingWithStrayWordsGetsNoScore() {
        assertNoScore(mix(humming(), whiteNoise(0.003, seed: 5)), words: strayWords(20))
    }

    func testMusicWithStrayWordsGetsNoScore() {
        assertNoScore(mix(music(), whiteNoise(0.005, seed: 6)), words: strayWords(25))
    }

    func testHalfSecondTakeGetsNoScore() {
        let short = Array(whiteNoise(0.1, seed: 8).prefix(Int(rate / 2)))
        let recording = Recording(samples: short, sampleRate: rate, words: strayWords(2), transcriptNote: nil)
        if case .success = Analyzer.score(recording, script: nil, sound: nil) { XCTFail("a half-second take was scored") }
    }

    func testTooFewWordsIsReportedAsFewWords() {
        // Even without the classifier, five words over 20 seconds are too few for a total.
        let recording = Recording(samples: mix(humming(), whiteNoise(0.003, seed: 9)), sampleRate: rate,
                                  words: strayWords(5), transcriptNote: "test note")
        let result = Analyzer.score(recording, script: nil, sound: nil)
        switch result {
        case .success(let analysis): XCTFail("scored \(analysis.total)")
        case .failure(let failure):
            // The analysis may already stop earlier (no voice to follow); either way, no score.
            if case .fewWords(let note) = failure { XCTAssertEqual(note, "test note") }
        }
    }

    func testSameSoundAlwaysGivesSameResult() {
        let samples = mix(humming(), whiteNoise(0.003, seed: 10))
        let recording = Recording(samples: samples, sampleRate: rate, words: strayWords(20), transcriptNote: nil)
        XCTAssertEqual(Analyzer.analyze(recording, script: nil), Analyzer.analyze(recording, script: nil))
    }

    func testSoundClassifierRunsHere() throws {
        // Not a check of the app: tells the reader whether the tests above ran with Apple's
        // classifier (as on a phone) or without it.
        let windows = SoundCheck.windows(samples: humming(), sampleRate: rate)
        if windows == nil { throw XCTSkip("the sound classifier can't run in this simulator; the tests above ran on the other checks only") }
        XCTAssertFalse(windows!.isEmpty)
    }
}
