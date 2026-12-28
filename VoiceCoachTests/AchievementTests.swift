import XCTest
@testable import VoiceCoach

/// Each achievement: made-up takes that should unlock it, and takes that must not.
/// Runs `AchievementRules` (the pure rules) and, for the collection, `TrophyStore`.
final class AchievementTests: XCTestCase {
    func earned(_ entry: HistoryEntry, earlier: [HistoryEntry] = [], finished: Bool = true) -> Set<Achievement> {
        AchievementRules.earned(entry: entry, earlier: earlier, finished: finished, calendar: Make.utc)
    }

    func measures(_ change: (inout Measures) -> Void) -> Measures {
        var made = Measures()
        change(&made)
        return made
    }

    func testPlainTakeEarnsNothing() {
        XCTAssertEqual(earned(Make.entry()), [])
    }

    // MARK: Um Avalanche, The Statue, Auctioneer

    func testThirtyUmsEarnUmAvalanche() {
        XCTAssertTrue(earned(Make.entry(measures: measures { $0.fillerCount = 30 })).contains(.umAvalanche))
    }

    func testTwentyNineUmsDoNotEarnUmAvalanche() {
        XCTAssertFalse(earned(Make.entry(measures: measures { $0.fillerCount = 29 })).contains(.umAvalanche))
    }

    func testPauseOverFifteenSecondsEarnsStatue() {
        XCTAssertTrue(earned(Make.entry(measures: measures { $0.longestPause = 15.1 })).contains(.statue))
    }

    func testPauseOfExactlyFifteenSecondsDoesNotEarnStatue() {
        XCTAssertFalse(earned(Make.entry(measures: measures { $0.longestPause = 15 })).contains(.statue))
    }

    func testOver220WordsAMinuteEarnsAuctioneer() {
        XCTAssertTrue(earned(Make.entry(measures: measures { $0.wordsPerMinute = 221 })).contains(.auctioneer))
    }

    func testPaceUnknownOr220DoesNotEarnAuctioneer() {
        XCTAssertFalse(earned(Make.entry(measures: measures { $0.wordsPerMinute = 220 })).contains(.auctioneer))
        XCTAssertFalse(earned(Make.entry(measures: measures { $0.wordsPerMinute = nil })).contains(.auctioneer))
    }

    func testTakeWithoutSavedMeasuresEarnsNoMeasureAchievement() {
        let result = earned(Make.entry(measures: nil))
        XCTAssertTrue(result.isDisjoint(with: [.umAvalanche, .statue, .auctioneer, .whisperMode]))
    }

    // MARK: Whisper Mode

    func loudness(_ db: Double, speaking: Double = 30) -> HistoryEntry {
        Make.entry(measures: measures { $0.loudLevelDB = db; $0.speakingSeconds = speaking })
    }

    func testQuieterThanThreeEarlierTakesEarnsWhisperMode() {
        let earlier = [loudness(-20), loudness(-22), loudness(-25)]
        XCTAssertTrue(earned(loudness(-30), earlier: earlier).contains(.whisperMode))
    }

    func testOnlyTwoEarlierTakesDoNotEarnWhisperMode() {
        XCTAssertFalse(earned(loudness(-30), earlier: [loudness(-20), loudness(-22)]).contains(.whisperMode))
    }

    func testWhisperModeNeedsTenSecondsOfSpeech() {
        let earlier = [loudness(-20), loudness(-22), loudness(-25)]
        XCTAssertFalse(earned(loudness(-30, speaking: 9), earlier: earlier).contains(.whisperMode))
    }

    func testNotTheQuietestDoesNotEarnWhisperMode() {
        let earlier = [loudness(-20), loudness(-22), loudness(-31)]
        XCTAssertFalse(earned(loudness(-30), earlier: earlier).contains(.whisperMode))
    }

    // MARK: Starburst and Robot Mode

    func testExpression95EarnsStarburstAnd94DoesNot() {
        XCTAssertTrue(earned(Make.entry(scores: ["expression": 95])).contains(.starburst))
        XCTAssertFalse(earned(Make.entry(scores: ["expression": 94])).contains(.starburst))
    }

    func testExpression10EarnsRobotModeAnd11DoesNot() {
        XCTAssertTrue(earned(Make.entry(scores: ["expression": 10])).contains(.robotMode))
        XCTAssertFalse(earned(Make.entry(scores: ["expression": 11])).contains(.robotMode))
    }

    func testNoExpressionScoreEarnsNeither() {
        XCTAssertTrue(earned(Make.entry(scores: [:])).isDisjoint(with: [.starburst, .robotMode]))
    }

    // MARK: Plot Twist

    func totals(_ values: [Int]) -> [HistoryEntry] { values.map { Make.entry(total: $0) } }

    func testWorstTakeThenBestEverEarnsPlotTwist() {
        XCTAssertTrue(earned(Make.entry(total: 81), earlier: totals([60, 70, 50])).contains(.plotTwist))
    }

    func testPlotTwistNeedsTheTakeBeforeToBeTheWorst() {
        XCTAssertFalse(earned(Make.entry(total: 90), earlier: totals([50, 70, 60])).contains(.plotTwist))
    }

    func testPlotTwistNeedsToBeatEveryEarlierTake() {
        XCTAssertFalse(earned(Make.entry(total: 70), earlier: totals([60, 70, 50])).contains(.plotTwist))
    }

    func testPlotTwistNeedsThreeEarlierTakes() {
        XCTAssertFalse(earned(Make.entry(total: 90), earlier: totals([70, 50])).contains(.plotTwist))
    }

    // MARK: Late Rehearsal

    func testTakeAt4AMEarnsLateRehearsal() {
        let date = Make.utc.date(from: DateComponents(year: 2027, month: 1, day: 15, hour: 4, minute: 59))!
        XCTAssertTrue(earned(Make.entry(date: date)).contains(.lateRehearsal))
    }

    func testTakeAt5AMDoesNotEarnLateRehearsal() {
        let date = Make.utc.date(from: DateComponents(year: 2027, month: 1, day: 15, hour: 5, minute: 0))!
        XCTAssertFalse(earned(Make.entry(date: date)).contains(.lateRehearsal))
    }

    // MARK: Method Actor

    func testTenthTakeOfOnePieceEarnsMethodActor() {
        let earlier = (0..<9).map { _ in Make.entry(piece: "gettysburg") }
        XCTAssertTrue(earned(Make.entry(piece: "gettysburg"), earlier: earlier).contains(.methodActor))
    }

    func testNinthTakeOrOtherPiecesDoNotEarnMethodActor() {
        let eight = (0..<8).map { _ in Make.entry(piece: "gettysburg") }
        let others = (0..<5).map { _ in Make.entry(piece: "dream") }
        XCTAssertFalse(earned(Make.entry(piece: "gettysburg"), earlier: eight + others).contains(.methodActor))
        XCTAssertFalse(earned(Make.entry(piece: nil), earlier: eight + eight).contains(.methodActor))
    }

    // MARK: Room achievements

    func fiveVillains() -> [RoomVillainResult] { (2...6).map { Make.villain("villain-\($0)") } }

    func testFinishingWithFiveVillainsEarnsSurvivedNightmare() {
        XCTAssertTrue(earned(Make.entry(villains: fiveVillains())).contains(.survivedNightmare))
    }

    func testFourVillainsOrUnfinishedTakeDoNotEarnSurvivedNightmare() {
        XCTAssertFalse(earned(Make.entry(villains: Array(fiveVillains().prefix(4)))).contains(.survivedNightmare))
        XCTAssertFalse(earned(Make.entry(villains: fiveVillains()), finished: false).contains(.survivedNightmare))
    }

    func testHostiliaBoredEarnsBoredHostilia() {
        let take = Make.entry(villains: [Make.villain("hostilia", clips: ["sour", "bored"], wonOver: true)])
        XCTAssertTrue(earned(take).contains(.boredHostilia))
    }

    func testHostiliaNotBoredDoesNotEarnBoredHostilia() {
        let take = Make.entry(villains: [Make.villain("hostilia", clips: ["sour"], wonOver: true)])
        XCTAssertFalse(earned(take).contains(.boredHostilia))
    }

    func testQuietChihuahuaEarnsSilenceTheChihuahua() {
        let take = Make.entry(villains: [Make.villain(AchievementRules.chihuahua)])
        XCTAssertTrue(earned(take).contains(.silenceChihuahua))
    }

    func testGrowlingChihuahuaDoesNotEarnSilenceTheChihuahua() {
        let take = Make.entry(villains: [Make.villain(AchievementRules.chihuahua, clips: ["growl"], reacted: true, setOffBy: ["fillers"])])
        XCTAssertFalse(earned(take).contains(.silenceChihuahua))
    }

    func testUnfinishedTakeOrNoDogDoesNotEarnSilenceTheChihuahua() {
        XCTAssertFalse(earned(Make.entry(villains: [Make.villain(AchievementRules.chihuahua)]), finished: false).contains(.silenceChihuahua))
        XCTAssertFalse(earned(Make.entry(villains: [Make.villain("villain-2")])).contains(.silenceChihuahua))
    }

    /// VERIFIED.md C4: the rule only looks for "growl", but the Chihuahua is set off with a random
    /// one of bark, growl and stare.
    func testBarkingChihuahuaDoesNotEarnSilenceTheChihuahua() {
        for clip in ["bark", "stare"] {
            let take = Make.entry(villains: [Make.villain(AchievementRules.chihuahua, clips: [clip], reacted: true, setOffBy: ["fillers"])])
            XCTExpectFailure("known bug C4: Silence the Chihuahua unlocks while he \(clip)s") {
                XCTAssertFalse(earned(take).contains(.silenceChihuahua), "dog played \(clip)")
            }
        }
    }

    // MARK: When a take counts as finished

    func testTakeToTheTimeLimitIsFinished() {
        XCTAssertTrue(AchievementRules.finished(duration: 58.6, maxSeconds: 60, wordsSpoken: nil, scriptWords: nil))
    }

    func testReadingNeedsNinetyPercentOfTheText() {
        XCTAssertTrue(AchievementRules.finished(duration: 30, maxSeconds: 60, wordsSpoken: 90, scriptWords: 100))
        XCTAssertFalse(AchievementRules.finished(duration: 30, maxSeconds: 60, wordsSpoken: 89, scriptWords: 100))
        XCTAssertFalse(AchievementRules.finished(duration: 30, maxSeconds: 60, wordsSpoken: nil, scriptWords: 100))
    }

    func testPromptNeedsTwentySecondsAndMostOfTheTime() {
        XCTAssertTrue(AchievementRules.finished(duration: 36, maxSeconds: 60, wordsSpoken: nil, scriptWords: nil))
        XCTAssertFalse(AchievementRules.finished(duration: 35, maxSeconds: 60, wordsSpoken: nil, scriptWords: nil))
        XCTAssertFalse(AchievementRules.finished(duration: 19, maxSeconds: 25, wordsSpoken: nil, scriptWords: nil))
    }
}

/// Achievements and cards settled by the collection (`TrophyStore`).
@MainActor
final class TrophyAchievementTests: XCTestCase {
    var suite = ""
    var defaults: UserDefaults!

    override func setUp() async throws {
        suite = "VoiceCoachTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    /// A take on `piece` where `villain` turned on the user over quiet delivery and stayed unhappy: earns a card.
    func shamed(by villain: String, piece: String?, total: Int = 60) -> HistoryEntry {
        Make.entry(total: total, piece: piece, villains: [Make.villain(villain, clips: ["sour"], reacted: true, setOffBy: ["quiet"])])
    }

    /// A take on `piece` where `villain` cracked (won over) without turning on the user.
    func wonOver(by villain: String, piece: String?) -> HistoryEntry {
        Make.entry(total: 80, piece: piece, villains: [Make.villain(villain, wonOver: true)])
    }

    func testCrackingTheVillainWhoShamedYouOnAPieceEarnsRedemptionArc() {
        let store = TrophyStore(defaults: defaults)
        let first = shamed(by: "villain-10", piece: "gettysburg")
        XCTAssertNotNil(store.record(entry: first, earlier: [], finished: true).card)
        let second = wonOver(by: "villain-10", piece: "gettysburg")
        XCTAssertTrue(store.record(entry: second, earlier: [first], finished: true).achievements.contains(.redemptionArc))
    }

    func testCrackingAVillainOnAnotherPieceDoesNotEarnRedemptionArc() {
        let store = TrophyStore(defaults: defaults)
        let first = shamed(by: "villain-10", piece: "gettysburg")
        store.record(entry: first, earlier: [], finished: true)
        let second = wonOver(by: "villain-10", piece: "dream")
        XCTAssertFalse(store.record(entry: second, earlier: [first], finished: true).achievements.contains(.redemptionArc))
    }

    /// VERIFIED.md C6: with cards saved before `shamedOn` existed, the first new card replaces the
    /// fallback, so older cards no longer count towards Redemption Arc.
    func testOlderCardsStillCountForRedemptionArcAfterANewCard() throws {
        let old = TrophyStore(defaults: defaults)
        old.record(entry: shamed(by: "villain-10", piece: "gettysburg"), earlier: [], finished: true)
        var state = old.state
        state.shamedOn = nil  // as saved by a build before shamedOn existed
        defaults.set(try JSONEncoder().encode(state), forKey: "trophies")

        let store = TrophyStore(defaults: defaults)
        XCTAssertEqual(store.state.cards.count, 1)
        XCTAssertNotNil(store.record(entry: shamed(by: "villain-12", piece: "dream"), earlier: [], finished: true).card)
        let awards = store.record(entry: wonOver(by: "villain-10", piece: "gettysburg"), earlier: [], finished: true)
        XCTExpectFailure("known bug C6: Redemption Arc forgets older cards after the first new card") {
            XCTAssertTrue(awards.achievements.contains(.redemptionArc))
        }
    }

    func testAnAchievementIsAnnouncedOnlyTheFirstTime() {
        let store = TrophyStore(defaults: defaults)
        var avalanche = Measures()
        avalanche.fillerCount = 40
        XCTAssertEqual(store.record(entry: Make.entry(measures: avalanche), earlier: [], finished: true).achievements, [.umAvalanche])
        XCTAssertEqual(store.record(entry: Make.entry(measures: avalanche), earlier: [], finished: true).achievements, [])
        XCTAssertTrue(store.isEarned(.umAvalanche))
    }

    func testVillainWhoStayedUnhappyGivesAShameCardAndWonOverGivesAWonOverCard() {
        let store = TrophyStore(defaults: defaults)
        XCTAssertNotNil(store.record(entry: shamed(by: "villain-10", piece: nil), earlier: [], finished: true).card)
        let calm = store.record(entry: wonOver(by: "villain-10", piece: nil), earlier: [], finished: true)
        XCTAssertNil(calm.card)
        XCTAssertNil(calm.wonOverCard, "a Won Over card needs a villain who turned on the user first")
        let turned = Make.entry(total: 85, villains: [Make.villain("villain-10", clips: ["sour", "beaten"], reacted: true, wonOver: true, setOffBy: ["quiet"])])
        let won = store.record(entry: turned, earlier: [], finished: true)
        XCTAssertNil(won.card)
        XCTAssertNotNil(won.wonOverCard)
    }
}
