import XCTest
@testable import VoiceCoach

/// The Room's director, fed the real cast list (`room.json`) and many seeded random rooms.
final class RoomDirectorTests: XCTestCase {
    let rooms = 10_000
    var cast: [RoomPerson] { Manifest.people }

    override func setUpWithError() throws {
        XCTAssertFalse(Manifest.people.isEmpty, "room.json is missing from the app bundle")
    }

    func room(_ mode: RoomMode, seed: UInt64) -> RoomDirector? {
        var generator = SeededGenerator(seed: seed)
        return RoomDirector(mode: mode, people: cast, using: &generator)
    }

    /// Share of each villain count, in percent.
    func shares(_ counts: [Int]) -> [Int: Double] {
        var tally: [Int: Int] = [:]
        for count in counts { tally[count, default: 0] += 1 }
        return tally.mapValues { Double($0) * 100 / Double(counts.count) }
    }

    func assertMatchesWeights(_ counts: [Int], file: StaticString = #filePath, line: UInt = #line) {
        let got = shares(counts)
        let expected: [Int: Double] = [1: 45, 2: 35, 3: 10, 4: 5, 5: 3, 6: 2]
        XCTAssertEqual(Set(got.keys).subtracting(expected.keys), [], "villain counts outside 1...6", file: file, line: line)
        for (count, share) in expected {
            // 10,000 rooms: one standard error is at most 0.5 points; allow about 5 of them.
            XCTAssertEqual(got[count] ?? 0, share, accuracy: 2.5, "\(count) villain(s): \(got[count] ?? 0)%", file: file, line: line)
        }
    }

    // MARK: Villain counts

    func testVillainCountDrawFollowsTheWeights() {
        var generator = SeededGenerator(seed: 42)
        assertMatchesWeights((0..<rooms).map { _ in RoomDirector.villainCount(using: &generator) })
    }

    func testHostileRoomsHaveTheRightNumberOfVillains() throws {
        var counts: [Int] = []
        for seed in 0..<UInt64(rooms) {
            let director = try XCTUnwrap(room(.hostile, seed: seed), "room \(seed) could not be cast")
            counts.append(director.seats.filter { $0.person.isVillain }.count)
        }
        assertMatchesWeights(counts)
    }

    func testEveryRoomHasTwelveDifferentPeople() throws {
        for seed in 0..<UInt64(2_000) {
            for mode in [RoomMode.friendly, .hostile] {
                let director = try XCTUnwrap(room(mode, seed: seed))
                XCTAssertEqual(director.seats.count, RoomLibrary.seats)
                XCTAssertEqual(Set(director.seats.map(\.person.id)).count, RoomLibrary.seats, "seed \(seed) \(mode)")
            }
        }
    }

    func testFriendlyRoomHasNoVillainsAndEveryRole() throws {
        for seed in 0..<UInt64(2_000) {
            let director = try XCTUnwrap(room(.friendly, seed: seed))
            XCTAssertFalse(director.seats.contains { $0.person.isVillain }, "seed \(seed)")
            XCTAssertEqual(Set(director.seats.map(\.person.role)), Set(RoomLibrary.roles), "seed \(seed)")
        }
    }

    func testRoomOffCastsNobody() {
        XCTAssertNil(room(.off, seed: 1))
    }

    // MARK: Young and old versions of a person

    func testCastListReallyHasBothVersionsOfSomePeople() {
        // Otherwise the next test would pass without checking anything.
        let ids = Set(cast.map(\.id))
        XCTAssertGreaterThanOrEqual(RoomDirector.alternates.filter { Set($0).isSubset(of: ids) }.count, 5)
    }

    func testYoungAndOldVersionsAreNeverInTheSameRoom() throws {
        for seed in 0..<UInt64(rooms) {
            for mode in [RoomMode.friendly, .hostile] {
                let ids = Set(try XCTUnwrap(room(mode, seed: seed)).seats.map(\.person.id))
                for group in RoomDirector.alternates {
                    XCTAssertLessThanOrEqual(ids.intersection(group).count, 1, "seed \(seed) \(mode): \(group)")
                }
            }
        }
    }

    // MARK: Between takes

    /// A take whose speaker has said nothing for seven seconds: a long pause the audience minds.
    func longSilence() -> RoomSignals {
        var signals = RoomSignals()
        signals.update(at: 3, wordCount: nil, fillerCount: nil)
        signals.update(at: 7, wordCount: nil, fillerCount: nil)
        return signals
    }

    func testResetForgetsWhatVillainsDid() throws {
        var director = try XCTUnwrap(room(.hostile, seed: 3))
        var generator = SeededGenerator(seed: 4)
        var signals = longSilence()
        signals.update(at: 7, wordCount: nil, fillerCount: nil)
        for _ in 0..<30 { for seat in director.seats.indices { _ = director.next(seat: seat, signals: signals, live: true, using: &generator) } }
        XCTAssertTrue(director.seats.contains { $0.reacted || !$0.clips.isEmpty }, "nobody reacted; the test did nothing")
        director.resetTake()
        for seat in director.seats {
            XCTAssertFalse(seat.reacted)
            XCTAssertFalse(seat.wonOver)
            XCTAssertTrue(seat.clips.isEmpty)
            XCTAssertTrue(seat.setOffBy.isEmpty)
        }
    }

    /// VERIFIED.md B2: `resetTake` does not reset `mood`, so a dropped take's bored faces are
    /// counted in the next take's report.
    func testResetForgetsHowTheFacesEnded() throws {
        var director = try XCTUnwrap(room(.friendly, seed: 5))
        var generator = SeededGenerator(seed: 6)
        let signals = longSilence()
        for _ in 0..<30 { for seat in director.seats.indices { _ = director.next(seat: seat, signals: signals, live: true, using: &generator) } }
        XCTAssertGreaterThan(director.report(heardWords: false).bored, 0, "nobody got bored; the test did nothing")
        director.resetTake()
        XCTExpectFailure("known bug B2: room mood carries over from a dropped take") {
            XCTAssertEqual(director.report(heardWords: false).bored, 0)
        }
    }

    /// VERIFIED.md B2: `resetTake` does not reset `signatureUsed`, so the latecomer never enters
    /// again in a new take in the same room.
    func testLatecomerCanEnterAgainInTheNextTake() throws {
        var director = try XCTUnwrap(room(.friendly, seed: 7))
        let latecomer = try XCTUnwrap(director.seats.firstIndex { $0.person.role == "latecomer" && $0.person.has("signature") })
        var generator = SeededGenerator(seed: 8)
        var early = RoomSignals()
        early.update(at: 1, wordCount: nil, fillerCount: nil)
        _ = director.next(seat: latecomer, signals: early, live: true, using: &generator)
        XCTAssertTrue(director.seats[latecomer].signatureUsed)
        director.resetTake()
        XCTExpectFailure("known bug B2: the latecomer's entrance is not reset between takes") {
            XCTAssertFalse(director.seats[latecomer].signatureUsed)
        }
    }

    func testBeforeTheTakeVillainsOnlyWait() throws {
        var director = try XCTUnwrap(room(.hostile, seed: 9))
        var generator = SeededGenerator(seed: 10)
        let signals = longSilence()
        for seat in director.seats.indices where director.seats[seat].person.isVillain {
            for _ in 0..<20 { XCTAssertEqual(director.next(seat: seat, signals: signals, live: false, using: &generator), RoomPerson.idle) }
        }
    }

    func testDirectorNeverAsksForAClipThePersonDoesNotHave() throws {
        for seed in 0..<UInt64(200) {
            var director = try XCTUnwrap(room(.hostile, seed: seed))
            var generator = SeededGenerator(seed: seed &+ 1000)
            let signals = longSilence()
            for _ in 0..<10 {
                for seat in director.seats.indices {
                    let clip = director.next(seat: seat, signals: signals, live: true, using: &generator)
                    XCTAssertTrue(director.seats[seat].person.has(clip), "\(director.seats[seat].person.id) asked for \(clip)")
                }
            }
        }
    }

    // MARK: The cast list

    /// VERIFIED.md B1: Hostilia has no "bored" clip in room.json, so Bored Hostilia can never be earned.
    func testHostiliaHasABoredClip() throws {
        let hostilia = try XCTUnwrap(cast.first { $0.id == AchievementRules.hostilia })
        XCTExpectFailure("known bug B1: Bored Hostilia can never be earned, she has no bored clip") {
            XCTAssertTrue(hostilia.has(RoomPerson.bored))
        }
    }

    func testChihuahuaIsInTheCast() {
        XCTAssertTrue(cast.contains { $0.id == AchievementRules.chihuahua && $0.isVillain })
    }

    /// B3 (plausible): a reaction listed in room.json whose clip is missing would still be
    /// counted as played. This checks the bundled clips instead. In CI no clips are bundled (they
    /// are not on GitHub), `RoomLibrary.people` is empty and this checks nothing; on the Mac with
    /// the clips it is a real check.
    func testEveryReactionOfTheBundledCastHasItsClip() {
        for person in RoomLibrary.people {
            for reaction in person.reactions {
                XCTAssertNotNil(RoomLibrary.clipURL(person: person.id, reaction: reaction), "\(person.id)-\(reaction).mp4 is missing")
            }
        }
    }
}
