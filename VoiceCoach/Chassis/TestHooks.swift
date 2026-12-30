import AVFoundation
import SwiftUI

// Stage 2 of design/test-plan-phase2.md: launch switches that put a DEBUG build into a known state
// for tests (see design/test-results-stage2.md). Everything that reads a switch is inside
// `#if DEBUG`; the three small shims below are compiled into Release too, where they do exactly
// what the code did before (Application Support, UserDefaults.standard, the system random generator).

/// Where the app keeps its files and settings. A DEBUG build launched with `-uiTest` gets a fresh,
/// separate folder and settings suite, so a test never touches real takes.
enum AppFolders {
    static var support: URL? {
        #if DEBUG
        if let folder = TestHooks.supportFolder { return folder }
        #endif
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
    }

    static var defaults: UserDefaults {
        #if DEBUG
        if let suite = TestHooks.defaults { return suite }
        #endif
        return .standard
    }
}

/// The Room's random choices. The system generator, unless a DEBUG build was launched with
/// `-roomSeed <n>`: then a repeatable sequence (SplitMix64), so the same room is cast every time.
struct RoomRandom: RandomNumberGenerator {
    private var system = SystemRandomNumberGenerator()
    #if DEBUG
    private var seeded: UInt64?
    init(seed: UInt64? = TestHooks.options.roomSeed) { seeded = seed }
    #else
    init() {}
    #endif

    mutating func next() -> UInt64 {
        #if DEBUG
        if var state = seeded {
            state &+= 0x9E37_79B9_7F4A_7C15
            seeded = state
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
        #endif
        return system.next()
    }
}

extension View {
    /// An accessibility identifier for the UI tests (Stage 3). DEBUG builds only: the App Store
    /// build's accessibility tree is unchanged.
    @ViewBuilder func testID(_ id: String, container: Bool = false) -> some View {
        #if DEBUG
        if container {
            accessibilityElement(children: .contain).accessibilityIdentifier(id)
        } else {
            accessibilityIdentifier(id)
        }
        #else
        self
        #endif
    }

    /// The `-uiTest` settings suite for @AppStorage and no animations. Does nothing otherwise.
    @ViewBuilder func testHooks() -> some View {
        #if DEBUG
        if TestHooks.options.uiTest {
            defaultAppStorage(AppFolders.defaults)
                .transaction { $0.disablesAnimations = true; $0.animation = nil }
        } else {
            self
        }
        #else
        self
        #endif
    }
}

#if DEBUG
/// The launch switches, read once from the command line. Unknown arguments are ignored, and a
/// switch with a missing or unreadable value is treated as absent.
struct LaunchOptions: Equatable {
    enum Villains: Equatable {
        /// Exactly this many villains (0 to 6), picked by the director.
        case count(Int)
        /// Exactly these villains, by id ("hostilia", "villain-12").
        case ids([String])
    }

    /// `-uiTest`: a fresh, separate save folder and settings, no animations, onboarding skipped.
    var uiTest = false
    /// `-uiTestOnboarding`: with `-uiTest`, show the first-run onboarding anyway.
    var showOnboarding = false
    /// `-seedHistory <empty|few|many|old|N>` (needs `-uiTest`).
    var seedHistory: String?
    /// `-fakeMic <fixture name | file path | silence>`.
    var fakeMic: String?
    /// `-fakeMicLoop`: play the fake microphone's file again and again instead of silence after it.
    var fakeMicLoop = false
    /// `-fakeTranscript <fixture name | file path | literal text>`.
    var fakeTranscript: String?
    /// `-fakeTranscriptDelay <seconds>`: how long the fake recogniser takes after Stop.
    var fakeTranscriptDelay = 0.0
    /// `-roomSeed <n>`.
    var roomSeed: UInt64?
    /// `-villains <n | id,id,...>`.
    var villains: Villains?
    /// `-interruptAt <seconds>`: an audio interruption (as from a phone call) this long into each take.
    var interruptAt: Double?
    /// `-placeholderRoom` (on with `-uiTest` too): solid-colour clips stand in for missing Room clips.
    var placeholderRoom = false

    init() {}

    init(arguments: [String]) {
        func value(_ name: String) -> String? {
            guard let index = arguments.lastIndex(of: name), index + 1 < arguments.count else { return nil }
            let next = arguments[index + 1]
            return next.isEmpty ? nil : next
        }
        uiTest = arguments.contains("-uiTest")
        showOnboarding = arguments.contains("-uiTestOnboarding")
        seedHistory = value("-seedHistory")
        fakeMic = value("-fakeMic")
        fakeMicLoop = arguments.contains("-fakeMicLoop")
        fakeTranscript = value("-fakeTranscript")
        fakeTranscriptDelay = value("-fakeTranscriptDelay").flatMap(Double.init).map { max(0, $0) } ?? 0
        roomSeed = value("-roomSeed").flatMap { UInt64($0) }
        if let text = value("-villains") {
            if let count = Int(text) {
                villains = .count(min(max(count, 0), 6))
            } else {
                let ids = text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                villains = ids.isEmpty ? nil : .ids(ids)
            }
        }
        interruptAt = value("-interruptAt").flatMap(Double.init).flatMap { $0 >= 0 && $0 <= 3600 ? $0 : nil }
        placeholderRoom = uiTest || arguments.contains("-placeholderRoom")
    }
}

enum TestHooks {
    /// The switches this launch was given. Tests may replace it.
    static var options = LaunchOptions(arguments: ProcessInfo.processInfo.arguments)

    static let fixtures = "TestFixtures"
    static let defaultsSuite = "VoiceCoachUITest"

    static var supportFolder: URL? {
        guard options.uiTest else { return nil }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("UITest", isDirectory: true)
    }

    static var defaults: UserDefaults? {
        options.uiTest ? UserDefaults(suiteName: defaultsSuite) : nil
    }

    /// Called first thing at launch, before any store reads its file.
    static func prepareAtLaunch() {
        guard options.uiTest, let folder = supportFolder else {
            if options.seedHistory != nil { print("TestHooks: -seedHistory needs -uiTest; ignored so real takes are safe") }
            return
        }
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        UserDefaults(suiteName: defaultsSuite)?.removePersistentDomain(forName: defaultsSuite)
        if !options.showOnboarding { defaults?.set(true, forKey: "onboardingDone") }
        UIView.setAnimationsEnabled(false)
        if let name = options.seedHistory, let data = seedHistory(name) {
            try? data.write(to: folder.appendingPathComponent("history.json"), options: .atomic)
        }
    }

    // MARK: Seeded history

    /// The history file for `-seedHistory`: "empty" (none), "few" (3 takes), "many" (35), "old"
    /// (3 takes in the format from before prints were kept), or a number of takes. Takes are one a
    /// day, the last one yesterday, with fixed made-up scores. Nil for "empty" or an unknown name.
    static func seedHistory(_ name: String, now: Date = Date()) -> Data? {
        let calendar = Calendar(identifier: .gregorian)
        func day(_ back: Int) -> Date {
            let start = calendar.startOfDay(for: now)
            return calendar.date(byAdding: .day, value: -back, to: start)?.addingTimeInterval(18 * 3600) ?? now
        }
        let count: Int
        switch name {
        case "empty": return nil
        case "few": count = 3
        case "many": count = 35
        case "old":
            let formatter = ISO8601DateFormatter()
            let takes = (0..<3).map { index in
                #"{"id":"00000000-0000-0000-0000-0000000001\#(String(format: "%02ld", index))","date":"\#(formatter.string(from: day(3 - index)))","total":\#(60 + index * 5),"scores":{"pace":\#(55 + index * 5),"clarity":70},"duration":30}"#
            }
            return Data("[\(takes.joined(separator: ","))]".utf8)
        default:
            guard let number = Int(name), number > 0 else { return nil }
            count = min(number, 500)
        }
        let entries = (0..<count).map { index -> HistoryEntry in
            let total = 50 + (index * 37) % 45
            var measures = Measures()
            measures.speakingSeconds = 28
            measures.wordCount = 70
            measures.wordsPerMinute = 150
            measures.fillerCount = index % 4
            measures.longestPause = 1.2
            var scores: [String: Int] = [:]
            for (offset, metric) in Metric.allCases.enumerated() {
                scores[metric.rawValue] = min(100, max(0, total - 10 + (index + offset * 7) % 21))
            }
            let take = SavedTake(type: VoiceType.allCases[index % VoiceType.allCases.count].rawValue,
                                 voiceprint: VoiceprintData.sample, measures: measures, skipNote: nil, spoken: nil)
            let id = UUID(uuidString: String(format: "00000000-0000-0000-0000-%012ld", index + 1)) ?? UUID()
            return HistoryEntry(id: id, date: day(count - index), total: total, scores: scores, duration: 30,
                                take: take, piece: nil, extras: nil)
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        // Sorted keys, so the same name gives the same bytes every time.
        encoder.outputFormatting = .sortedKeys
        return try? encoder.encode(entries)
    }

    // MARK: Fake microphone and words

    /// A bundled fixture (`TestFixtures/<name>.<ext>`), or a file path.
    static func fixtureURL(_ name: String, ext: String) -> URL? {
        if name.hasPrefix("/") {
            return FileManager.default.fileExists(atPath: name) ? URL(fileURLWithPath: name) : nil
        }
        let base = (name as NSString).pathExtension.isEmpty ? name : (name as NSString).deletingPathExtension
        return Bundle.main.url(forResource: base, withExtension: ext, subdirectory: fixtures)
    }

    /// The words for `-fakeTranscript`, or nil when the switch is off.
    static func fakeWords() -> [SpokenWord]? {
        guard let source = options.fakeTranscript else { return nil }
        return fakeWords(source)
    }

    /// A JSON fixture or file (`[{"text": "Good", "start": 0.6, "duration": 0.3}, ...]`), or else
    /// the text itself: its words one every 0.4 s (150 a minute) from 0.6 s.
    static func fakeWords(_ source: String) -> [SpokenWord] {
        struct Word: Decodable { let text: String; let start: Double; let duration: Double; let confidence: Double? }
        if let url = fixtureURL(source, ext: "json"), let data = try? Data(contentsOf: url),
           let words = try? JSONDecoder().decode([Word].self, from: data) {
            return words.map { SpokenWord(text: $0.text, start: $0.start, duration: $0.duration, confidence: $0.confidence ?? 0.9) }
        }
        return source.split(whereSeparator: { $0.isWhitespace }).enumerated().map { index, word in
            SpokenWord(text: String(word), start: 0.6 + Double(index) * 0.4, duration: 0.32, confidence: 0.9)
        }
    }

    /// Posts the system's "audio interrupted" notice `options.interruptAt` seconds after a take
    /// starts, while `stillCurrent` says the same take is going (recording or finishing).
    @MainActor static func armInterruption(stillCurrent: @escaping @MainActor () -> Bool) {
        guard let seconds = options.interruptAt else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard stillCurrent() else { return }
            NotificationCenter.default.post(
                name: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance(),
                userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue])
        }
    }

    // MARK: The Room

    /// The villains a hostile room is cast with and how many of them sit in it: the director's
    /// own draw, unless `-villains` fixes the number or names them (alternates are not checked then).
    static func villains(shuffled: [RoomPerson], drawn: Int, people: [RoomPerson]) -> ([RoomPerson], Int) {
        switch options.villains {
        case .count(let count):
            return (shuffled, count)
        case .ids(let ids):
            var taken = Set<String>()
            let named = ids.filter { taken.insert($0).inserted }.compactMap { id in people.first { $0.id == id && $0.isVillain } }
            return (named, min(named.count, 6))
        case nil:
            return (shuffled, drawn)
        }
    }

    // MARK: Placeholder Room clips

    /// A solid-colour clip for a Room clip that is not in this build, when placeholders are on.
    static func placeholderClip(person: String) -> URL? {
        guard options.placeholderRoom else { return nil }
        let villain = person == "hostilia" || person.hasPrefix("villain-")
        return Bundle.main.url(forResource: villain ? "placeholder-villain" : "placeholder-ordinary",
                               withExtension: "mp4", subdirectory: fixtures)
    }
}

/// The sound `-fakeMic` plays into the recorder, as mono samples.
struct FakeMicSource {
    let samples: [Float]
    let sampleRate: Double
    let loops: Bool

    var duration: Double { Double(samples.count) / sampleRate }

    func sample(at index: Int) -> Float {
        guard !samples.isEmpty else { return 0 }
        if index < samples.count { return samples[index] }
        return loops ? samples[index % samples.count] : 0
    }

    /// "silence", a bundled fixture (m4a, wav, caf or aiff) or a file path. Nil if it can't be read.
    static func load(_ name: String, loops: Bool = false) -> FakeMicSource? {
        if name == "silence" { return FakeMicSource(samples: [], sampleRate: 16_000, loops: false) }
        let url = ["m4a", "wav", "caf", "aiff"].lazy.compactMap { TestHooks.fixtureURL(name, ext: $0) }.first
        guard let url, let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil,
              let channel = buffer.floatChannelData?[0] else { return nil }
        let samples = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
        return FakeMicSource(samples: samples, sampleRate: file.processingFormat.sampleRate, loops: loops)
    }
}
#endif
