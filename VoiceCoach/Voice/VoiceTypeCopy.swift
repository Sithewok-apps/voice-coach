import Foundation

/// What each voice type says about a take. Every sentence states only what the type's rule
/// guarantees was measured. No population statistics, no promises.
extension VoiceType {
    /// One or two sentences that are true to the rule that picked this type.
    var summary: String {
        switch self {
        case .firecracker:
            return "Quick and full of movement. Your words came fast and your pitch travelled a long way, which gives a take real energy."
        case .storyteller:
            return "Your pitch rises and falls a lot. That movement is what keeps a story alive and a listener following."
        case .spark:
            return "You speak quickly and keep things moving. This take had real pace and drive."
        case .sage:
            return "Unhurried, with real pauses between thoughts. You leave room for an idea to land before the next one."
        case .velvet:
            return "Smooth and even. Your pitch stayed close to home, which gives a calm, settled sound."
        case .anchor:
            return "Even loudness and well-placed pauses. This take was composed and easy to follow."
        case .navigator:
            return "Direct and tidy. Very few filler words made it into this take, so each point arrived clean."
        case .diplomat:
            return "Balanced. Nothing we measured in this take was pushed to an extreme, which makes for an even, easy listen."
        case .auctioneer:
            return "Very fast and still clear. This take ran at 200 words a minute or more, and the words were still recognised cleanly."
        case .metronome:
            return "Almost perfectly even. Your phrases in this take were close to the same length, and your loudness barely moved."
        case .rollercoaster:
            return "Huge pitch swings. Your voice travelled up and down well past the top of our Expression scale in this take."
        case .sphinx:
            return "Long, deliberate silences. This take had at least two pauses of two seconds or more, and close to a third of it was quiet."
        case .siren:
            return "Very melodic and very steady, with no filler words. Your pitch moved a long way in this take while your loudness and pauses stayed even."
        case .oracle:
            return "Slow, spacious and exact. Long pauses, no filler words, and nearly every word in this take was recognised with high confidence."
        case .phoenix:
            return "A soft, level start, then a strong finish. By the last third of this take your voice was clearly louder and your pitch was moving freely."
        case .kraken:
            return "It starts low and quiet, then surges. The last third of this take was far louder than the first, and your pitch climbed with it."
        }
    }

    /// One thing to try next.
    var growthTip: String {
        switch self {
        case .firecracker:
            return "Give your best line some room: slow down for one sentence and pause after it."
        case .storyteller:
            return "Land your key sentence on silence: stop for one full beat right after it."
        case .spark:
            return "Add colour: lift your pitch on the one word that matters most in each sentence."
        case .sage:
            return "Keep the pauses, but move a little faster inside each phrase so the energy holds."
        case .velvet:
            return "Pick one key word in each sentence and lift your pitch on it to add shape."
        case .anchor:
            return "Let your pitch move a touch more, so steady never turns into flat."
        case .navigator:
            return "Work on evenness next: keep your loudness level right to the end of each sentence."
        case .diplomat:
            return "Exaggerate one thing, a longer pause or a bigger pitch lift, and see how the take changes."
        case .auctioneer:
            return "Pick the one sentence that matters most and say it at half speed. The contrast gives it weight."
        case .metronome:
            return "Break the pattern once: one short phrase, then a full beat of silence, so a key point stands out."
        case .rollercoaster:
            return "Choose where the big swings go. Keep two sentences nearly level, then let the next one move."
        case .sphinx:
            return "Keep one long pause for the moment that matters and shorten the others to a single beat."
        case .siren:
            return "Try the same take a little quieter and see whether the melody holds at a lower volume."
        case .oracle:
            return "Add a little pitch movement inside each phrase, so calm doesn't drift towards flat."
        case .phoenix:
            return "Start the next take the way this one finished: one full breath, then begin at that energy."
        case .kraken:
            return "Use the surge on purpose: hold back for the set-up and save the rise for your main point."
        }
    }
}
