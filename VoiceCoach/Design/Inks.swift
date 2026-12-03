import SwiftUI

/// The pair of colours one voice type prints in. The lines of a print run from `core` on the
/// innermost ring to `edge` on the outermost, glowing on the dark stage.
struct Ink: Equatable {
    let core: UInt32
    let edge: UInt32

    /// The colour of a ring. `fraction` is 0 for the innermost ring and 1 for the outermost.
    func color(at fraction: Double) -> Color {
        Theme.mix(core, edge, fraction)
    }

    /// The colour of the light round the lines.
    var glow: Color { Theme.mix(core, edge, 0.5) }
    /// A deep tint of the ink, for the stage glow behind that type's print.
    var stageGlow: Color { Theme.mix(core, 0x0B0918, 0.72) }
}

extension VoiceType {
    /// Every type's colours, in this one place. Common types each have their own hue; the rare
    /// tier leans metallic; the very rare run between two different colours.
    var ink: Ink {
        switch self {
        // Common: one hue each.
        case .storyteller: return Ink(core: 0x8F6BFF, edge: 0xFF8FD6)   // violet into pink
        case .spark: return Ink(core: 0xFF7A3D, edge: 0xFFD86B)         // orange into yellow
        case .anchor: return Ink(core: 0x45D98A, edge: 0x7FEBD9)        // green into aqua
        case .navigator: return Ink(core: 0x3F9BFF, edge: 0x8AD4FF)     // blue
        case .velvet: return Ink(core: 0xD96BE0, edge: 0xFF9CC0)        // orchid into rose
        case .sage: return Ink(core: 0x6478FF, edge: 0xA9B4FF)          // periwinkle
        case .firecracker: return Ink(core: 0xFF4D6D, edge: 0xFF9E80)   // crimson into coral
        case .diplomat: return Ink(core: 0xA6D94A, edge: 0xE8F28A)      // lime
        // Rare: metallic.
        case .auctioneer: return Ink(core: 0xC9794A, edge: 0xFFCFA8)    // copper
        case .metronome: return Ink(core: 0x9AA6B8, edge: 0xF2F5FA)     // silver
        case .rollercoaster: return Ink(core: 0xB08A4A, edge: 0xF0D6A0) // bronze
        case .sphinx: return Ink(core: 0xD4B24A, edge: 0xFFF2B8)        // gold
        // Very rare: two-tone.
        case .siren: return Ink(core: 0x4FF0D0, edge: 0xFFD36A)         // sea green into gold
        case .oracle: return Ink(core: 0xFFC94A, edge: 0xB79CFF)        // gold into violet
        case .phoenix: return Ink(core: 0xFF5A3D, edge: 0xFFE07A)       // ember into gold
        case .kraken: return Ink(core: 0x3D5CFF, edge: 0x7FF5E0)        // deep blue into ice green
        }
    }
}
