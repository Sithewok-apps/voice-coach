import AVFoundation
import Foundation

/// The sound of each take, kept as a small AAC file (.m4a, mono) in Application Support on this
/// iPhone. Nothing here uploads anything: the folder is left out of device backups and its files
/// are protected while the phone is locked. Not main-actor isolated: encoding runs off the main thread.
enum TakeAudio {
    /// The first take's audio is kept for good, plus this many of the most recent.
    static let keepLatest = 30
    /// Bits per second to ask the AAC encoder for, in order of preference. If the encoder refuses all
    /// of them for the microphone's sample rate, it is left to choose its own.
    static let bitRates = [40_000, 48_000, 32_000]
    static let folderName = "Recordings"
    /// The one recording that got no score. A fixed name, so there is never more than one and a
    /// leftover (the app was closed by force) is cleared at the next launch.
    static let unscoredID = UUID(uuidString: "00000000-0000-0000-0000-0000000000FF")!

    static var folder: URL? {
        AppFolders.support?
            .appendingPathComponent(folderName, isDirectory: true)
    }

    static func url(for id: UUID) -> URL? {
        folder?.appendingPathComponent(id.uuidString + ".m4a")
    }

    static func exists(_ id: UUID) -> Bool {
        guard let url = url(for: id) else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }

    /// How many recordings are on this iPhone.
    static func count() -> Int {
        guard let folder = TakeAudio.folder, let files = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return 0 }
        return files.filter { $0.hasSuffix(".m4a") && !$0.hasSuffix(partSuffix) }.count
    }

    /// Saves a take's audio off the main thread, then deletes the audio of takes that are no longer kept.
    /// Returns when it is done: false when the audio couldn't be saved.
    static func keep(samples: [Float], sampleRate: Double, id: UUID, dropping leavers: [UUID] = []) async -> Bool {
        await Task.detached(priority: .userInitiated) {
            let saved = TakeAudio.save(samples: samples, sampleRate: sampleRate, id: id)
            TakeAudio.delete(leavers)
            return saved
        }.value
    }

    /// Encodes the samples as AAC and writes them. Returns false when the audio couldn't be saved;
    /// the take itself (print, words, scores) is not affected.
    @discardableResult
    static func save(samples: [Float], sampleRate: Double, id: UUID) -> Bool {
        guard !samples.isEmpty, sampleRate > 0, let folder = preparedFolder(), let target = url(for: id) else { return false }
        guard let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: 1, interleaved: false),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channels = buffer.floatChannelData else { return false }
        let channel = channels[0]
        for index in 0..<samples.count { channel[index] = samples[index] }
        buffer.frameLength = AVAudioFrameCount(samples.count)

        let part = folder.appendingPathComponent(id.uuidString + partSuffix)
        var choices: [Int?] = bitRates.map { Optional($0) }
        choices.append(nil)
        for bitRate in choices {
            try? FileManager.default.removeItem(at: part)
            guard write(buffer, to: part, sampleRate: sampleRate, bitRate: bitRate) else { continue }
            try? FileManager.default.removeItem(at: target)
            guard (try? FileManager.default.moveItem(at: part, to: target)) != nil else { break }
            protect(target)
            return true
        }
        try? FileManager.default.removeItem(at: part)
        return false
    }

    static func delete(_ ids: [UUID]) {
        for id in ids {
            if let url = url(for: id) { try? FileManager.default.removeItem(at: url) }
        }
    }

    /// Deletes every recording. Prints, words and scores are kept.
    static func deleteAll() {
        guard let folder = TakeAudio.folder else { return }
        try? FileManager.default.removeItem(at: folder)
    }

    /// Locked with the phone, but a take that ended because the phone was locked can still be written.
    private static let protection = FileProtectionType.completeUnlessOpen
    private static let partSuffix = ".part.m4a"

    /// Creates the folder if needed: protected while the phone is locked, and left out of backups.
    private static func preparedFolder() -> URL? {
        guard var folder = TakeAudio.folder else { return nil }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                    attributes: [.protectionKey: protection])
        } catch {
            return nil
        }
        try? FileManager.default.setAttributes([.protectionKey: protection], ofItemAtPath: folder.path)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? folder.setResourceValues(values)
        return folder
    }

    private static func protect(_ url: URL) {
        try? FileManager.default.setAttributes([.protectionKey: protection], ofItemAtPath: url.path)
    }

    /// Writes one AAC file. The file is closed when `file` goes out of scope at the end of the `do`.
    private static func write(_ buffer: AVAudioPCMBuffer, to url: URL, sampleRate: Double, bitRate: Int?) -> Bool {
        var settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: 1
        ]
        if let bitRate { settings[AVEncoderBitRateKey] = bitRate }
        do {
            let file = try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
            try file.write(from: buffer)
            return true
        } catch {
            return false
        }
    }
}
