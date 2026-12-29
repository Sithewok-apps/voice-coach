import AVFoundation
import XCTest
@testable import VoiceCoach

/// Stage 2: the DEBUG launch switches (Chassis/TestHooks.swift). Each test sets
/// `TestHooks.options` itself and the old value is put back after it.
final class LaunchOptionsTests: XCTestCase {
    func testNoSwitchesMeansEverythingOff() {
        XCTAssertEqual(LaunchOptions(arguments: ["VoiceCoach"]), LaunchOptions())
        let off = LaunchOptions(arguments: ["VoiceCoach"])
        XCTAssertFalse(off.uiTest)
        XCTAssertFalse(off.placeholderRoom)
        XCTAssertNil(off.fakeMic)
        XCTAssertNil(off.fakeTranscript)
        XCTAssertNil(off.roomSeed)
        XCTAssertNil(off.villains)
        XCTAssertNil(off.interruptAt)
    }

    func testEverySwitchIsRead() {
        let options = LaunchOptions(arguments: [
            "VoiceCoach", "-uiTest", "-uiTestOnboarding", "-seedHistory", "many", "-fakeMic", "speech-ums", "-fakeMicLoop",
            "-fakeTranscript", "speech-ums", "-fakeTranscriptDelay", "2.5", "-roomSeed", "42",
            "-villains", "3", "-interruptAt", "12.5",
        ])
        XCTAssertTrue(options.uiTest)
        XCTAssertTrue(options.showOnboarding)
        XCTAssertEqual(options.seedHistory, "many")
        XCTAssertEqual(options.fakeMic, "speech-ums")
        XCTAssertTrue(options.fakeMicLoop)
        XCTAssertEqual(options.fakeTranscript, "speech-ums")
        XCTAssertEqual(options.fakeTranscriptDelay, 2.5)
        XCTAssertEqual(options.roomSeed, 42)
        XCTAssertEqual(options.villains, .count(3))
        XCTAssertEqual(options.interruptAt, 12.5)
        XCTAssertTrue(options.placeholderRoom, "-uiTest turns the placeholder clips on")
    }

    func testVillainsByName() {
        XCTAssertEqual(LaunchOptions(arguments: ["-villains", "hostilia, villain-12"]).villains, .ids(["hostilia", "villain-12"]))
        XCTAssertEqual(LaunchOptions(arguments: ["-villains", "9"]).villains, .count(6), "at most six villains")
        XCTAssertEqual(LaunchOptions(arguments: ["-villains", "-2"]).villains, .count(0))
        XCTAssertNil(LaunchOptions(arguments: ["-villains", " , "]).villains)
    }

    func testMissingOrBadValuesAreIgnored() {
        XCTAssertNil(LaunchOptions(arguments: ["-roomSeed"]).roomSeed)
        XCTAssertNil(LaunchOptions(arguments: ["-roomSeed", "abc"]).roomSeed)
        XCTAssertNil(LaunchOptions(arguments: ["-interruptAt", "-3"]).interruptAt)
        XCTAssertNil(LaunchOptions(arguments: ["-interruptAt", "soon"]).interruptAt)
        XCTAssertEqual(LaunchOptions(arguments: ["-fakeTranscriptDelay", "-1"]).fakeTranscriptDelay, 0)
        XCTAssertTrue(LaunchOptions(arguments: ["-placeholderRoom"]).placeholderRoom)
    }

    func testTheTestHostWasLaunchedWithNoSwitches() {
        XCTAssertFalse(LaunchOptions(arguments: ProcessInfo.processInfo.arguments).uiTest)
        XCTAssertNil(LaunchOptions(arguments: ProcessInfo.processInfo.arguments).fakeMic)
    }
}

@MainActor
final class FakeTakeTests: XCTestCase {
    private var saved = LaunchOptions()

    override func setUp() {
        super.setUp()
        saved = TestHooks.options
    }

    override func tearDown() {
        TestHooks.options = saved
        super.tearDown()
    }

    private func recording(_ name: String) throws -> Recording {
        let source = try XCTUnwrap(FakeMicSource.load(name), "\(name).m4a is missing from TestFixtures")
        return Recording(samples: source.samples, sampleRate: source.sampleRate, words: TestHooks.fakeWords(name), transcriptNote: nil)
    }

    private func describe(_ result: Result<Analysis, AnalysisFailure>) -> String {
        switch result {
        case .success(let analysis):
            let parts = Metric.allCases.map { "\($0.rawValue) \(analysis.scores[$0].map(String.init) ?? "-")" }
            return "total \(analysis.total) (\(parts.joined(separator: ", ")))"
        case .failure(let failure):
            return "no score: \(failure)"
        }
    }

    // MARK: Fixtures

    func testFixturesAreInTheDebugBuild() throws {
        for name in ["speech-clear", "speech-ums", "speech-pauses"] {
            let source = try XCTUnwrap(FakeMicSource.load(name), name)
            XCTAssertEqual(source.sampleRate, 16_000)
            XCTAssertGreaterThan(source.duration, 19, name)
            XCTAssertLessThan(source.duration, 26, name)
            let words = TestHooks.fakeWords(name)
            XCTAssertGreaterThanOrEqual(words.count, 60, name)
            XCTAssertEqual(words.map(\.start), words.map(\.start).sorted(), "\(name): words in time order")
            XCTAssertLessThan(words.last?.start ?? 99, source.duration, "\(name): every word is inside the sound")
        }
        XCTAssertEqual(Analyzer.countFillers(Analyzer.words(in: TestHooks.fakeWords("speech-ums"))), 10)
        XCTAssertEqual(Analyzer.countFillers(Analyzer.words(in: TestHooks.fakeWords("speech-clear"))), 0)
    }

    func testFakeMicSources() throws {
        XCTAssertNil(FakeMicSource.load("no-such-file"))
        let silence = try XCTUnwrap(FakeMicSource.load("silence"))
        XCTAssertEqual(silence.sample(at: 123_456), 0)
        let once = try XCTUnwrap(FakeMicSource.load("speech-clear"))
        let looped = try XCTUnwrap(FakeMicSource.load("speech-clear", loops: true))
        let index = once.samples.count + 8_000
        XCTAssertEqual(once.sample(at: index), 0, "silence after the file")
        XCTAssertEqual(looped.sample(at: index), once.samples[8_000], "the file again")
    }

    func testFakeTranscriptAsText() {
        let words = TestHooks.fakeWords("um so um I began")
        XCTAssertEqual(words.map(\.text), ["um", "so", "um", "I", "began"])
        for (word, start) in zip(words, [0.6, 1.0, 1.4, 1.8, 2.2]) {
            XCTAssertEqual(word.start, start, accuracy: 0.0001)
        }
    }

    // MARK: Deterministic score

    /// The totals the three fake takes got on GitHub's macOS 26 runner (run 52387778054). If a new
    /// Xcode or simulator moves one, look at why before changing the number here.
    static let expectedTotals = ["speech-clear": 79, "speech-ums": 56, "speech-pauses": 86]

    /// The fake voice plus its fixed words always give the same Voice Score, through the app's
    /// own scoring (`Analyzer.scoreInBackground`, sound classifier included).
    func testFakeTakesAlwaysGetTheSameScore() async throws {
        var results: [String: Analysis] = [:]
        for name in ["speech-clear", "speech-ums", "speech-pauses"] {
            let take = try recording(name)
            let first = await Analyzer.scoreInBackground(take)
            let second = await Analyzer.scoreInBackground(take)
            print("STAGE2-SCORE \(name): \(describe(first))")
            XCTAssertEqual(describe(first), describe(second), "\(name): the same take scored twice")
            guard case .success(let analysis) = first else {
                XCTFail("\(name) got \(describe(first))")
                continue
            }
            results[name] = analysis
            XCTAssertEqual(analysis.total, Self.expectedTotals[name], "\(name): \(describe(first))")
        }
        if let clear = results["speech-clear"], let ums = results["speech-ums"] {
            XCTAssertEqual(ums.measures.fillerCount, 10)
            XCTAssertLessThan(ums.scores[.fillers] ?? 100, clear.scores[.fillers] ?? 0, "ums cost Fillers points")
            XCTAssertEqual(clear.scores[.fillers], 100)
            XCTAssertEqual(ums.scores[.fillers], 0)
        }
        if let pauses = results["speech-pauses"] {
            XCTAssertGreaterThanOrEqual(pauses.measures.longestPause, 2.0, "the two long pauses are measured")
        }
    }

    // MARK: Through the recorder

    /// `-fakeMic` + `-fakeTranscript` run a whole take through `Recorder` (no microphone, no
    /// permission prompt) and the take scores as the file does.
    @MainActor
    func testFakeMicTakeGoesThroughTheRecorder() async throws {
        TestHooks.options = LaunchOptions(arguments: ["-fakeMic", "speech-clear", "-fakeTranscript", "speech-clear"])
        let direct = try recording("speech-clear")
        let recorder = Recorder()
        let done = expectation(description: "take finished")
        var got: Recording?
        recorder.onFinish = { recording in
            got = recording
            done.fulfill()
        }
        await recorder.start(maxSeconds: direct.duration + 0.5)
        XCTAssertEqual(recorder.phase, .recording)
        try await Task.sleep(nanoseconds: 3_000_000_000)
        let live = recorder.liveWords?.count ?? 0
        XCTAssertGreaterThan(live, 3, "words arrive as the take reaches them")
        XCTAssertLessThan(live, direct.words?.count ?? 0)
        await fulfillment(of: [done], timeout: direct.duration + 15)
        let take = try XCTUnwrap(got)
        XCTAssertEqual(take.sampleRate, 16_000)
        XCTAssertEqual(take.duration, direct.duration + 0.5, accuracy: 0.6)
        XCTAssertEqual(take.words, direct.words)
        let viaRecorder = await Analyzer.scoreInBackground(take)
        let viaFile = await Analyzer.scoreInBackground(direct)
        print("STAGE2-SCORE recorder speech-clear: \(describe(viaRecorder))")
        guard case .success(let a) = viaRecorder, case .success(let b) = viaFile else {
            return XCTFail("recorder take: \(describe(viaRecorder)); file: \(describe(viaFile))")
        }
        XCTAssertEqual(Double(a.total), Double(b.total), accuracy: 2, "the recorder's take scores as the file does")
    }

    /// Counts the system "audio interrupted" notices while `body` runs.
    @MainActor
    private func countingInterruptions(_ body: () async throws -> Void) async rethrows -> Int {
        final class Count: @unchecked Sendable { var value = 0 }
        let count = Count()
        let observer = NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { _ in
            count.value += 1
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        try await body()
        return count.value
    }

    /// VERIFIED.md A3: a phone call mid-take throws the whole take away.
    @MainActor
    func testInterruptionMidTakeKeepsTheTake() async throws {
        TestHooks.options = LaunchOptions(arguments: ["-fakeMic", "speech-clear", "-fakeTranscript", "speech-clear", "-interruptAt", "1.5"])
        let recorder = Recorder()
        var delivered = false
        recorder.onFinish = { _ in delivered = true }
        let notices = try await countingInterruptions {
            await recorder.start(maxSeconds: 10)
            try await Task.sleep(nanoseconds: 2_500_000_000)
        }
        XCTAssertEqual(notices, 1, "-interruptAt sends one notice")
        XCTAssertNotEqual(recorder.phase, .recording, "the recorder heard the interruption")
        XCTExpectFailure("known bug A3: an interruption mid-take throws the whole take away") {
            XCTAssertTrue(delivered, "the take recorded before the call is kept")
        }
        recorder.cancel()
    }

    /// VERIFIED.md A3b: an interruption in the seconds after Stop, while the words are still
    /// coming, discards a finished take.
    @MainActor
    func testInterruptionAfterStopKeepsTheTake() async throws {
        TestHooks.options = LaunchOptions(arguments: ["-fakeMic", "speech-clear", "-fakeTranscript", "speech-clear",
                                                      "-fakeTranscriptDelay", "2", "-interruptAt", "1.5"])
        let recorder = Recorder()
        var delivered = false
        recorder.onFinish = { _ in delivered = true }
        let notices = try await countingInterruptions {
            await recorder.start(maxSeconds: 10)
            try await Task.sleep(nanoseconds: 1_000_000_000)
            await recorder.stop()
        }
        XCTAssertEqual(notices, 1, "the notice came while the take was finishing")
        XCTExpectFailure("known bug A3b: an interruption after Stop discards a finished take") {
            XCTAssertTrue(delivered, "a take stopped before the interruption is kept")
        }
        recorder.cancel()
    }
}

@MainActor
final class TestStateTests: XCTestCase {
    private var saved = LaunchOptions()

    override func setUp() {
        super.setUp()
        saved = TestHooks.options
    }

    override func tearDown() {
        TestHooks.options = saved
        super.tearDown()
    }

    private func decode(_ data: Data?) throws -> [HistoryEntry] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([HistoryEntry].self, from: XCTUnwrap(data))
    }

    // MARK: Seeded history

    func testSeededHistories() throws {
        let now = Make.baseDate
        XCTAssertNil(TestHooks.seedHistory("empty", now: now))
        XCTAssertNil(TestHooks.seedHistory("nonsense", now: now))
        XCTAssertEqual(try decode(TestHooks.seedHistory("few", now: now)).count, 3)
        XCTAssertEqual(try decode(TestHooks.seedHistory("12", now: now)).count, 12)
        let many = try decode(TestHooks.seedHistory("many", now: now))
        XCTAssertEqual(many.count, 35)
        XCTAssertEqual(Set(many.map(\.id)).count, 35)
        XCTAssertTrue(many.allSatisfy { $0.date < now && $0.take != nil && (0...100).contains($0.total) })
        XCTAssertEqual(TestHooks.seedHistory("many", now: now), TestHooks.seedHistory("many", now: now), "the same every time")
    }

    func testOldFormatSeedLoadsInTheStore() throws {
        let name = "seed-old-test.json"
        let url = try XCTUnwrap(AppFolders.support).appendingPathComponent(name)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try XCTUnwrap(TestHooks.seedHistory("old")).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let store = HistoryStore(filename: name)
        XCTAssertEqual(store.entries.count, 3)
        XCTAssertTrue(store.entries.allSatisfy { $0.take == nil })
    }

    /// `-uiTest -seedHistory few`: a separate, fresh folder and settings suite, onboarding done.
    @MainActor
    func testUITestLaunchUsesItsOwnFreshFolder() throws {
        let real = try XCTUnwrap(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first)
        XCTAssertEqual(AppFolders.support, real)
        XCTAssertTrue(AppFolders.defaults === UserDefaults.standard)

        TestHooks.options = LaunchOptions(arguments: ["-uiTest", "-seedHistory", "few"])
        defer {
            UIView.setAnimationsEnabled(true)
            if let folder = TestHooks.supportFolder { try? FileManager.default.removeItem(at: folder) }
            UserDefaults(suiteName: TestHooks.defaultsSuite)?.removePersistentDomain(forName: TestHooks.defaultsSuite)
        }
        let folder = try XCTUnwrap(AppFolders.support)
        XCTAssertNotEqual(folder, real)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("left over".utf8).write(to: folder.appendingPathComponent("stale.txt"))
        AppFolders.defaults.set("x", forKey: "staleKey")

        TestHooks.prepareAtLaunch()
        XCTAssertFalse(FileManager.default.fileExists(atPath: folder.appendingPathComponent("stale.txt").path), "fresh folder")
        XCTAssertNil(AppFolders.defaults.string(forKey: "staleKey"), "fresh settings")
        XCTAssertTrue(AppFolders.defaults.bool(forKey: "onboardingDone"))
        XCTAssertFalse(UserDefaults.standard.dictionaryRepresentation().keys.contains("staleKey"), "real settings untouched")
        XCTAssertEqual(HistoryStore().entries.count, 3)
        XCTAssertEqual(TakeAudio.folder?.deletingLastPathComponent(), folder)
    }

    // MARK: The Room

    func testRoomSeedCastsTheSameRoom() throws {
        XCTAssertFalse(Manifest.people.isEmpty)
        func room(_ seed: UInt64) -> [String]? {
            var generator = RoomRandom(seed: seed)
            return RoomDirector(mode: .hostile, people: Manifest.people, using: &generator)?.seats.map { $0.person.id }
        }
        let first = try XCTUnwrap(room(42))
        XCTAssertEqual(room(42), first)
        XCTAssertNotEqual(room(43), first)
        var system = RoomRandom(seed: nil)
        XCTAssertNotEqual(system.next(), system.next())
    }

    func testVillainsSwitchFixesTheNumber() {
        for count in [0, 1, 4, 6] {
            TestHooks.options = LaunchOptions(arguments: ["-villains", String(count)])
            for seed in 0..<40 {
                var generator = RoomRandom(seed: UInt64(seed))
                let cast = RoomDirector.cast(mode: .hostile, people: Manifest.people, using: &generator)
                XCTAssertEqual(cast.filter(\.isVillain).count, count, "seed \(seed)")
                XCTAssertEqual(cast.count, RoomLibrary.seats)
            }
        }
    }

    func testVillainsSwitchNamesTheVillains() {
        TestHooks.options = LaunchOptions(arguments: ["-villains", "hostilia,villain-12,nobody"])
        for seed in 0..<20 {
            var generator = RoomRandom(seed: UInt64(seed))
            let cast = RoomDirector.cast(mode: .hostile, people: Manifest.people, using: &generator)
            XCTAssertEqual(Set(cast.filter(\.isVillain).map(\.id)), ["hostilia", "villain-12"], "seed \(seed)")
        }
        var generator = RoomRandom(seed: 1)
        XCTAssertFalse(RoomDirector.cast(mode: .friendly, people: Manifest.people, using: &generator).contains { $0.isVillain },
                       "a friendly room still has no villains")
    }

    func testPlaceholderClips() async throws {
        TestHooks.options = LaunchOptions()
        XCTAssertNil(TestHooks.placeholderClip(person: "nodder-1"), "off unless asked for")
        TestHooks.options = LaunchOptions(arguments: ["-placeholderRoom"])
        let villain = try XCTUnwrap(TestHooks.placeholderClip(person: "hostilia"))
        let ordinary = try XCTUnwrap(TestHooks.placeholderClip(person: "nodder-1"))
        XCTAssertEqual(villain.lastPathComponent, "placeholder-villain.mp4")
        XCTAssertEqual(ordinary.lastPathComponent, "placeholder-ordinary.mp4")
        XCTAssertEqual(TestHooks.placeholderClip(person: "villain-7"), villain)
        for url in [villain, ordinary] {
            let seconds = try await AVURLAsset(url: url).load(.duration).seconds
            XCTAssertEqual(seconds, RoomTilePlayer.clipSeconds, accuracy: 0.2, url.lastPathComponent)
        }
    }
}
