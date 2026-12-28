import XCTest
@testable import VoiceCoach

/// The history file (`HistoryStore`): round trip, old and damaged files, the take whose audio is kept.
/// Each test uses its own file name in the app's Application Support folder and removes it after.
@MainActor
final class HistorySavingTests: XCTestCase {
    var fileName = ""
    var folder: URL { FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0] }
    var fileURL: URL { folder.appendingPathComponent(fileName) }

    override func setUp() async throws {
        fileName = "test-history-\(UUID().uuidString).json"
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: fileURL.path)
        try? FileManager.default.removeItem(at: fileURL)
    }

    func date(_ offset: Double) -> Date { Make.baseDate.addingTimeInterval(offset) }

    func write(_ json: String) throws { try Data(json.utf8).write(to: fileURL) }

    /// Backups `HistoryStore` made of a file with exactly these bytes.
    func backups(of data: Data) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("history.bad-") && (try? Data(contentsOf: $0)) == data }
    }

    func removeBackups(of data: Data) throws {
        for url in try backups(of: data) { try? FileManager.default.removeItem(at: url) }
    }

    func testTakesSurviveARelaunch() {
        let store = HistoryStore(filename: fileName)
        XCTAssertTrue(store.entries.isEmpty)
        var extras = TakeExtras()
        extras.oneTake = true
        store.add(Make.analysis(total: 61), date: date(0), piece: "gettysburg", extras: extras)
        store.add(Make.analysis(total: 74), date: date(60))
        XCTAssertFalse(store.saveFailed)

        let reopened = HistoryStore(filename: fileName)
        XCTAssertEqual(reopened.entries, store.entries)
        XCTAssertEqual(reopened.entries.map(\.total), [61, 74])
        XCTAssertEqual(reopened.entries.first?.piece, "gettysburg")
        XCTAssertEqual(reopened.entries.first?.extras?.oneTake, true)
        XCTAssertEqual(reopened.entries.last?.analysis?.scores[.fillers], 80)
    }

    func testEmptyExtrasAreNotStored() {
        let store = HistoryStore(filename: fileName)
        XCTAssertNil(store.add(Make.analysis(), date: date(0), extras: TakeExtras()).extras)
    }

    func testTakeNumbersCountFromOne() {
        let store = HistoryStore(filename: fileName)
        let first = store.add(Make.analysis(), date: date(0))
        let second = store.add(Make.analysis(), date: date(1))
        XCTAssertEqual(store.number(of: first), 1)
        XCTAssertEqual(store.number(of: second), 2)
        XCTAssertEqual(store.number(of: Make.entry()), 0)
    }

    func testOldFormatTakeWithoutPrintStillLoads() throws {
        try write(#"[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","date":"2026-01-01T10:00:00Z","total":66,"scores":{"pace":60,"clarity":70},"duration":30}]"#)
        let store = HistoryStore(filename: fileName)
        XCTAssertEqual(store.entries.count, 1)
        XCTAssertEqual(store.entries.first?.total, 66)
        XCTAssertEqual(store.entries.first?.score(.pace), 60)
        XCTAssertNil(store.entries.first?.take)
        XCTAssertNil(store.entries.first?.analysis)
    }

    func testOneDamagedTakeDoesNotHideTheOthersAndIsBackedUp() throws {
        let good = HistoryStore(filename: fileName)
        good.add(Make.analysis(total: 50), date: date(0))
        good.add(Make.analysis(total: 55), date: date(1))
        var text = try String(contentsOf: fileURL, encoding: .utf8)
        text.removeLast()  // the closing "]"
        text += #",{"id":"not a uuid","total":"lots"}]"#
        try write(text)
        let data = try Data(contentsOf: fileURL)
        defer { try? removeBackups(of: data) }

        let store = HistoryStore(filename: fileName)
        XCTAssertEqual(store.entries.map(\.total), [50, 55])
        XCTAssertEqual(try backups(of: data).count, 1, "the damaged file was not backed up")
    }

    func testCorruptFileIsBackedUpBeforeTheNextSave() throws {
        try write("{ this is not json")
        let data = try Data(contentsOf: fileURL)
        defer { try? removeBackups(of: data) }
        let store = HistoryStore(filename: fileName)
        XCTAssertTrue(store.entries.isEmpty)
        store.add(Make.analysis(), date: date(0))
        XCTAssertEqual(try backups(of: data).count, 1, "the corrupt file was overwritten with no copy kept")
        XCTAssertEqual(HistoryStore(filename: fileName).entries.count, 1)
    }

    func testTakesAreInDateOrderAfterLoading() {
        let store = HistoryStore(filename: fileName)
        store.add(Make.analysis(total: 2), date: date(100))
        store.add(Make.analysis(total: 1), date: date(0))
        XCTAssertEqual(HistoryStore(filename: fileName).entries.map(\.total), [1, 2])
    }

    func testFirstTakeAndLatestThirtyKeepTheirAudio() {
        let store = HistoryStore(filename: fileName)
        let entries = (0..<(TakeAudio.keepLatest + 5)).map { store.add(Make.analysis(), date: date(Double($0))) }
        let leavers = Set(store.audioLeavers)
        XCTAssertEqual(leavers.count, 4)
        XCTAssertFalse(leavers.contains(entries[0].id), "the first take is kept for good")
        XCTAssertTrue(leavers.isDisjoint(with: entries.suffix(TakeAudio.keepLatest).map(\.id)))
    }

    /// VERIFIED.md C2: after the clock was set back for one take, the history is re-sorted by date
    /// on load and the take kept for good is picked by position, so the real first take loses its audio.
    func testRealFirstTakeKeepsItsAudioAfterAClockChange() {
        let store = HistoryStore(filename: fileName)
        let first = store.add(Make.analysis(), date: date(0))
        store.add(Make.analysis(), date: date(-400 * 86_400))  // the clock was set back a year
        for index in 1...(TakeAudio.keepLatest + 1) { store.add(Make.analysis(), date: date(Double(index))) }
        let reopened = HistoryStore(filename: fileName)
        XCTExpectFailure("known bug C2: after a clock change the wrong take's audio is deleted") {
            XCTAssertFalse(reopened.audioLeavers.contains(first.id))
        }
    }

    /// VERIFIED.md A5 (plausible on a phone): a history file that can't be read (here: no read
    /// permission, standing in for a file still locked before first unlock) is treated as empty,
    /// no copy is kept, and the next take overwrites every earlier one.
    func testUnreadableHistoryIsNotOverwritten() throws {
        let store = HistoryStore(filename: fileName)
        for index in 0..<3 { store.add(Make.analysis(), date: date(Double(index))) }
        let original = try Data(contentsOf: fileURL)
        defer { try? removeBackups(of: original) }
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: fileURL.path)
        if (try? Data(contentsOf: fileURL)) != nil {
            throw XCTSkip("file permissions are not enforced here, so an unreadable file can't be simulated")
        }
        let locked = HistoryStore(filename: fileName)
        locked.add(Make.analysis(), date: date(10))
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: fileURL.path)
        let kept = HistoryStore(filename: fileName).entries.count
        let copies = try backups(of: original).count
        XCTExpectFailure("known bug A5: an unreadable history file is treated as empty and then overwritten") {
            XCTAssertTrue(kept >= 4 || copies > 0, "kept \(kept) takes, \(copies) backups")
        }
    }

    /// VERIFIED.md C3 (plausible; no source of NaN is known today): one non-finite number makes
    /// every later save fail, not only that take's.
    func testOneBadNumberDoesNotBlockLaterSaves() {
        let store = HistoryStore(filename: fileName)
        store.add(Make.analysis(longestPause: .nan), date: date(0))
        store.add(Make.analysis(), date: date(1))
        XCTExpectFailure("known bug C3: one NaN in any take blocks every later history save") {
            XCTAssertFalse(store.saveFailed)
        }
    }
}

/// Trophies, cards and their numbers (`TrophyStore`, saved in UserDefaults).
@MainActor
final class TrophySavingTests: XCTestCase {
    var suite = ""
    var defaults: UserDefaults!

    override func setUp() async throws {
        suite = "VoiceCoachTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    func shamed(_ villain: String = "villain-10", total: Int = 60) -> HistoryEntry {
        Make.entry(total: total, villains: [Make.villain(villain, clips: ["sour"], reacted: true, setOffBy: ["quiet"])])
    }

    func avalanche() -> HistoryEntry {
        var measures = Measures()
        measures.fillerCount = 40
        return Make.entry(measures: measures)
    }

    func testTrophiesAndCardsSurviveARelaunch() {
        let store = TrophyStore(defaults: defaults)
        store.record(entry: avalanche(), earlier: [], finished: true)
        store.record(entry: shamed(), earlier: [], finished: true)
        let reopened = TrophyStore(defaults: defaults)
        XCTAssertEqual(reopened.state, store.state)
        XCTAssertTrue(reopened.isEarned(.umAvalanche))
        XCTAssertEqual(reopened.state.cards.count, 1)
    }

    func testCardNumbersNeverRepeatEvenAfterRemovingACard() {
        let store = TrophyStore(defaults: defaults)
        for villain in ["villain-10", "villain-12", "villain-18"] { store.record(entry: shamed(villain), earlier: [], finished: true) }
        store.remove(store.state.cards[2])
        store.record(entry: shamed("villain-20"), earlier: [], finished: true)
        let reopened = TrophyStore(defaults: defaults)
        reopened.record(entry: shamed("villain-21"), earlier: [], finished: true)
        XCTAssertEqual(reopened.state.cards.map(\.serial), [1, 2, 4, 5])
    }

    func testRemovedCardStaysRemoved() {
        let store = TrophyStore(defaults: defaults)
        store.record(entry: shamed(), earlier: [], finished: true)
        store.remove(store.state.cards[0])
        XCTAssertTrue(TrophyStore(defaults: defaults).state.cards.isEmpty)
    }

    func testStateFromBeforeWonOverCardsStillLoads() throws {
        let store = TrophyStore(defaults: defaults)
        store.record(entry: shamed(), earlier: [], finished: true)
        let saved = try XCTUnwrap(defaults.data(forKey: "trophies"))
        var json = try XCTUnwrap(try JSONSerialization.jsonObject(with: saved) as? [String: Any])
        json.removeValue(forKey: "wonOver")
        json.removeValue(forKey: "nextWonOverSerial")
        json.removeValue(forKey: "shamedOn")
        defaults.set(try JSONSerialization.data(withJSONObject: json), forKey: "trophies")
        let reopened = TrophyStore(defaults: defaults)
        XCTAssertEqual(reopened.state.cards.count, 1)
        XCTAssertEqual(reopened.state.nextSerial, 2)
    }

    /// VERIFIED.md C1: state the build can't decode (here: a card with a kind of slip from a newer
    /// build) is replaced by an empty collection, and the next take saves over everything.
    func testTrophiesFromANewerBuildAreNotWiped() throws {
        let store = TrophyStore(defaults: defaults)
        store.record(entry: avalanche(), earlier: [], finished: true)
        store.record(entry: shamed(), earlier: [], finished: true)
        let saved = try XCTUnwrap(defaults.data(forKey: "trophies"))
        let newer = try XCTUnwrap(String(data: saved, encoding: .utf8)).replacingOccurrences(of: #""slip":"quiet""#, with: #""slip":"fromTheFuture""#)
        XCTAssertNotEqual(Data(newer.utf8), saved, "the test could not plant a newer card")
        defaults.set(Data(newer.utf8), forKey: "trophies")

        let older = TrophyStore(defaults: defaults)
        older.record(entry: shamed("villain-12"), earlier: [], finished: true)
        let after = TrophyStore(defaults: defaults)
        XCTExpectFailure("known bug C1: one decode failure wipes all trophies, cards and serials") {
            XCTAssertTrue(after.isEarned(.umAvalanche), "Um Avalanche was lost")
            XCTAssertGreaterThanOrEqual(after.state.nextSerial, 3, "card numbers started again")
        }
    }
}
