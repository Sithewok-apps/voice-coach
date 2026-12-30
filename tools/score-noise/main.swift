// Scoring harness: runs the app's real scoring code (Voice/*.swift) on test sounds on the Mac.
// Build: see README.md in this folder. Words are simulated (the Mac can't run the iPhone recogniser here):
// they are spread over the loud parts of the sound, like a recogniser that heard every word.
import Foundation
import AVFoundation
let sr = 16000.0
let voiceLevel = -12.0
let text = "Four score and seven years ago our fathers brought forth on this continent a new nation, conceived in liberty, and dedicated to the proposition that all men are created equal. Now we are engaged in a great civil war, testing whether that nation, or any nation so conceived and so dedicated, can long endure."
func noise(_ n: Int, _ amp: Float) -> [Float] { var g = SystemRandomNumberGenerator(); return (0..<n).map { _ in Float.random(in: -1...1, using: &g) * amp } }
func hum(_ n: Int, _ f: Double, _ amp: Float) -> [Float] { (0..<n).map { i in let t = Double(i)/sr; return amp*Float(sin(2*Double.pi*f*t) + 0.5*sin(4*Double.pi*f*t) + 0.3*sin(6*Double.pi*f*t)) } }
func add(_ a: [Float], _ b: [Float]) -> [Float] { zip(a,b).map(+) }
/// Every voice at the same loudness. The noise below has a fixed size, and Macs' `say` voices differ
/// by 6 dB and more, so without this the noise cases tested a different voice-to-noise gap on each Mac.
func leveled(_ s: [Float]) -> [Float] {
  let levels = Envelope.frameLevels(samples: s, sampleRate: sr).sorted(); guard !levels.isEmpty else { return s }
  let gain = Float(pow(10, (voiceLevel - levels[levels.count * 95 / 100]) / 20))
  return s.map { $0 * gain }
}
func load(_ path: String) -> [Float] {
  let f = try! AVAudioFile(forReading: URL(fileURLWithPath: path))
  let fmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sr, channels: 1, interleaved: false)!
  let conv = AVAudioConverter(from: f.processingFormat, to: fmt)!
  let inBuf = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length))!; try! f.read(into: inBuf)
  let out = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(Double(f.length) * sr / f.processingFormat.sampleRate) + 1000)!
  var done = false
  conv.convert(to: out, error: nil) { _, st in if done { st.pointee = .noDataNow; return nil }; done = true; st.pointee = .haveData; return inBuf }
  return leveled(Array(UnsafeBufferPointer(start: out.floatChannelData![0], count: Int(out.frameLength))))
}
/// `count` words spread over the frames within 25 dB of the loud level (or over the whole take when `evenly`).
func fakeWords(_ s: [Float], count: Int, evenly: Bool = false) -> [SpokenWord] {
  let tokens = Analyzer.tokens(of: text); guard count > 0 else { return [] }
  let levels = Envelope.frameLevels(samples: s, sampleRate: sr)
  let loud = levels.sorted()[levels.count * 95 / 100]
  let frames = evenly ? Array(levels.indices) : levels.indices.filter { levels[$0] > loud - 25 }
  return (0..<count).map { k in
    let f = frames[min(frames.count - 1, k * frames.count / count)]
    return SpokenWord(text: tokens[k % tokens.count], start: Double(f) * 0.02, duration: 0.25, confidence: 0.9) }
}
let dir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let sp = load("\(dir)/speech.aiff"); let n = sp.count
var mus = [Float](repeating: 0, count: n); let notes = [220.0, 247, 262, 294, 330, 294, 262, 247]
for i in 0..<n { let t = Double(i)/sr; let f = notes[(i / 8000) % notes.count]; mus[i] = 0.05*Float(sin(2*Double.pi*f*t)) }
var hums = [Float](repeating: 0, count: n); for i in 0..<n { let t = Double(i)/sr; let f = 140 + 25*sin(2*Double.pi*0.3*t); hums[i] = 0.1*Float(sin(2*Double.pi*f*t)) }
let words = Analyzer.tokens(of: text).count
struct Case { let name: String; let s: [Float]; let w: [SpokenWord]; let expect: String }
var cases: [Case] = []
func c(_ name: String, _ s: [Float], _ w: [SpokenWord], _ expect: String) { cases.append(Case(name: name, s: s, w: w, expect: expect)) }
c("hiss", noise(n, 0.01), [], "none")
c("fan hum", add(hum(n, 60, 0.05), noise(n, 0.01)), [], "none")
c("humming, nothing recognised", add(hums, noise(n, 0.003)), [], "none")
c("humming + 20 stray words", add(hums, noise(n, 0.003)), fakeWords(hums, count: 20, evenly: true), "none")
c("music + 25 stray words", add(mus, noise(n, 0.005)), fakeWords(mus, count: 25, evenly: true), "none")
let sing = load("\(dir)/sing.aiff")
c("singing the words", sing, fakeWords(sing, count: words), "none")
c("speech, no transcript", sp, [], "none")
c("speech", sp, fakeWords(sp, count: words), "score")
c("speech + fan", add(sp, hum(n, 60, 0.03)), fakeWords(sp, count: words), "score")
let padded = [Float](repeating: 0, count: 24000) + sp + [Float](repeating: 0, count: 24000)
c("speech, some room noise", add(padded, noise(padded.count, 0.06)), fakeWords(padded, count: words), "score")
c("speech, loud room noise", add(padded, noise(padded.count, 0.15)), fakeWords(padded, count: words), "score+note|none")
c("speech, quiet room, pauses at ends", add(padded, noise(padded.count, 0.002)), fakeWords(padded, count: words), "score")
c("faint far voice (1%)", add(sp.map { $0 * 0.01 }, noise(n, 0.001)), fakeWords(sp, count: words), "score")
let slow = load("\(dir)/slow.aiff"); c("slow reading (~100 wpm)", slow, fakeWords(slow, count: words), "score")
let fast = load("\(dir)/fast.aiff"); c("fast reading (~250 wpm)", fast, fakeWords(fast, count: words), "score")
let pauses = load("\(dir)/pauses.aiff"); c("three dramatic pauses", pauses, fakeWords(pauses, count: words - 10), "score")
var failures = 0
for k in cases {
  let r = Recording(samples: k.s, sampleRate: sr, words: k.w.isEmpty ? nil : k.w, transcriptNote: nil)
  let sound = SoundCheck.windows(samples: k.s, sampleRate: sr)
  let got: String
  switch Analyzer.score(r, script: nil, sound: sound) {
  case .success(let a):
    got = a.skipNote?.contains("noisy") == true ? "score+note" : "score"
    print(String(format: "%-30@", k.name as NSString), "→", a.total, a.scores.sorted { $0.key.rawValue < $1.key.rawValue }.map { "\($0.key.rawValue)=\($0.value)" }.joined(separator: " "), String(format: "wpm %.0f", a.measures.wordsPerMinute ?? 0), got == "score+note" ? "[noisy-room note]" : "")
  case .failure(let f):
    got = "none"; print(String(format: "%-30@", k.name as NSString), "→ no score:", f)
  }
  // Voice only about 9 dB over the noise: a rough score with the note, or an honest "couldn't follow
  // your voice". Which one depends on the voice. A score without the note would be wrong.
  if !k.expect.split(separator: "|").contains(Substring(got)) { failures += 1; print("   ✗ expected", k.expect) }
}
print(failures == 0 ? "ALL AS EXPECTED" : "\(failures) UNEXPECTED")
