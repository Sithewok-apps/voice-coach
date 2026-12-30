import XCTest
@testable import VoiceCoach

/// Bugs from design/review-build36/VERIFIED.md that had no test before they were fixed.
final class HeardWordsTests: XCTestCase {
    private func words(_ text: String, from start: Double, timed: Bool = true) -> [SpokenWord] {
        text.split(separator: " ").enumerated().map {
            SpokenWord(text: String($0.element), start: timed ? start + Double($0.offset) * 0.5 : 0, duration: timed ? 0.4 : 0, confidence: 0.9)
        }
    }
    private func text(_ heard: HeardWords) -> String { heard.words.map(\.text).joined(separator: " ") }

    func testGrowingTranscriptIsReplacedNotRepeated() {
        var heard = HeardWords()
        heard.add(words("four score", from: 1), closes: false)
        heard.add(words("four score and seven", from: 1), closes: false)
        XCTAssertEqual(text(heard), "four score and seven")
    }

    func testWordsWithoutTimesAreReplacedNotRepeated() {
        var heard = HeardWords()
        heard.add(words("four score", from: 0, timed: false), closes: false)
        heard.add(words("four score and", from: 0, timed: false), closes: false)
        heard.add(words("four score and seven", from: 1), closes: true)
        XCTAssertEqual(text(heard), "four score and seven")
    }

    /// A1: the recogniser closes a stretch at a pause and starts again from nothing.
    func testWordsBeforeAPauseAreKept() {
        var heard = HeardWords()
        heard.add(words("four score and seven", from: 1), closes: true)
        heard.add(words("our", from: 0, timed: false), closes: false)
        heard.add(words("our fathers", from: 6), closes: true)
        heard.add(words("brought forth", from: 12), closes: true)
        XCTAssertEqual(text(heard), "four score and seven our fathers brought forth")
    }

    func testTheSameOpeningWordAfterAPauseLosesNothing() {
        var heard = HeardWords()
        heard.add(words("so", from: 1), closes: true)
        heard.add(words("so we", from: 0, timed: false), closes: false)
        heard.add(words("so we begin", from: 6), closes: true)
        XCTAssertEqual(text(heard), "so so we begin")
    }

    func testAFullTranscriptAfterAClosedStretchIsNotDoubled() {
        var heard = HeardWords()
        heard.add(words("four score", from: 1), closes: true)
        heard.add(words("four score our fathers", from: 1), closes: true)
        XCTAssertEqual(text(heard), "four score our fathers")
        heard.add(words("brought forth", from: 12), closes: true)
        heard.add(words("four score our fathers brought forth", from: 1), closes: true)
        XCTAssertEqual(text(heard), "four score our fathers brought forth")
    }
}

final class SmallFixesTests: XCTestCase {
    func testPhonesOwnEnglishIsTriedFirst() {
        XCTAssertEqual(Array(Recorder.englishChoices(preferred: ["en_GB", "de_DE"]).prefix(2)), ["en-GB", "en-US"])
        XCTAssertEqual(Recorder.englishChoices(preferred: ["de_DE"]).first, "en-US")
    }

    func testLongerTakesWaitLongerForTheirWords() {
        XCTAssertEqual(SpeechSession.patience(for: 0), 4)
        XCTAssertEqual(SpeechSession.patience(for: 180), 10)
    }

    /// C12
    @MainActor
    func testSettingTheClockBackKeepsTheStreak() throws {
        let suite = "FixesTests.streak"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let streak = Streak(defaults: defaults, calendar: Make.utc)
        for day in 0..<3 { streak.markToday(now: Make.baseDate.addingTimeInterval(Double(day) * 86_400)) }
        streak.markToday(now: Make.baseDate.addingTimeInterval(86_400))
        XCTAssertEqual(streak.count, 3)
        streak.markToday(now: Make.baseDate.addingTimeInterval(3 * 86_400))
        XCTAssertEqual(streak.count, 4)
        // Marked with the clock a month ahead, then corrected: it goes on, and is not stuck.
        streak.markToday(now: Make.baseDate.addingTimeInterval(33 * 86_400))
        let today = Make.baseDate.addingTimeInterval(4 * 86_400)
        streak.markToday(now: today)
        XCTAssertEqual(streak.current(now: today), 1)
        streak.markToday(now: today.addingTimeInterval(86_400))
        XCTAssertEqual(streak.count, 2)
    }

    /// C8
    @MainActor
    func testDeletingTheLastSpeechLeavesNoCopies() throws {
        let name = "fixes-tests-speeches.json"
        let folder = try XCTUnwrap(AppFolders.support)
        defer { try? FileManager.default.removeItem(at: folder.appendingPathComponent(name)) }
        func copies() -> Int {
            ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasPrefix("own-speeches.bad-") }.count
        }
        let before = copies()
        let store = OwnSpeechStore(filename: name)
        let speech = OwnSpeech(id: UUID(), title: "Toast", text: "One two three four five", created: Date(), updated: Date())
        store.save(speech)
        store.delete(speech)
        XCTAssertTrue(OwnSpeechStore(filename: name).speeches.isEmpty)
        XCTAssertLessThanOrEqual(copies(), before)
    }

    /// C1: what couldn't be read is set aside before it is written over.
    @MainActor
    func testUnreadableTrophiesAreSetAside() throws {
        let suite = "FixesTests.trophies"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let junk = Data("not json".utf8)
        defaults.set(junk, forKey: "trophies")
        let store = TrophyStore(defaults: defaults)
        var measures = Measures()
        measures.fillerCount = 40
        store.record(entry: Make.entry(measures: measures), earlier: [], finished: true)
        XCTAssertEqual(defaults.data(forKey: "trophies.unreadable"), junk)
        XCTAssertTrue(TrophyStore(defaults: defaults).isEarned(.umAvalanche))
    }
}

/// These need the Room's video clips, which are not on GitHub: skipped there, real on the Mac.
@MainActor
final class CollectionTests: XCTestCase {
    private let suite = "FixesTests.collection"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        if RoomLibrary.people.isEmpty { throw XCTSkip("no Room clips in this build") }
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    override func tearDown() async throws { defaults?.removePersistentDomain(forName: suite) }

    func testRoguesGalleryNeedsEveryVillain() {
        let store = TrophyStore(defaults: defaults)
        let ids = TrophyStore.rogues.map(\.id)
        XCTAssertGreaterThan(ids.count, 10)
        for id in ids.dropLast() {
            let awards = store.record(entry: Make.entry(villains: [Make.villain(id, wonOver: true)]), earlier: [], finished: true)
            XCTAssertEqual(awards.newRogues, [id])
            XCTAssertFalse(awards.achievements.contains(.roguesGallery))
        }
        let last = store.record(entry: Make.entry(villains: [Make.villain(ids[ids.count - 1], wonOver: true)]), earlier: [], finished: true)
        XCTAssertTrue(last.achievements.contains(.roguesGallery))
    }

    func testFullHouseNeedsEveryFace() {
        let store = TrophyStore(defaults: defaults)
        let ids = TrophyStore.everyone.map(\.id)
        func take(_ people: [String]) -> HistoryEntry {
            let plain = Make.entry(villains: [])
            var extras = plain.extras
            extras?.room?.people = people
            return HistoryEntry(id: UUID(), date: plain.date, total: 70, scores: [:], duration: 60, take: plain.take, piece: nil, extras: extras)
        }
        XCTAssertFalse(store.record(entry: take(Array(ids.dropLast())), earlier: [], finished: true).achievements.contains(.fullHouse))
        XCTAssertTrue(store.record(entry: take([ids[ids.count - 1]]), earlier: [], finished: true).achievements.contains(.fullHouse))
    }
}
