import SwiftUI

/// The colours one voice type prints in: ink on paper by day, light on black by night.
/// Two-ink types run from the first colour at the centre of the print to the second at its edge.
struct Ink: Equatable {
    let day: UInt32
    var dayEdge: UInt32? = nil
    let night: UInt32
    var nightEdge: UInt32? = nil

    var dayColor: Color { Theme.rgb(day) }
    var nightColor: Color { Theme.rgb(night) }
    /// A dark tint of the night colour, for the glow behind a night print.
    var nightGlow: Color { Ink.mix(night, 0x0E0D0B, 0.8) }

    /// The colour of a ring. `fraction` is 0 for the innermost ring and 1 for the outermost.
    func color(at fraction: Double, night isNight: Bool) -> Color {
        let t = min(max(fraction, 0), 1)
        if isNight {
            // Night lines brighten towards the edge, as in the mockups, unless a second ink is set.
            return Ink.mix(night, nightEdge ?? Ink.lighten(night, by: 0.35), t)
        }
        guard let dayEdge else { return Theme.rgb(day) }
        return Ink.mix(day, dayEdge, t)
    }

    private static func parts(_ hex: UInt32) -> (red: Double, green: Double, blue: Double) {
        (Double((hex >> 16) & 0xFF) / 255, Double((hex >> 8) & 0xFF) / 255, Double(hex & 0xFF) / 255)
    }

    private static func mix(_ first: UInt32, _ second: UInt32, _ t: Double) -> Color {
        let a = parts(first)
        let b = parts(second)
        return Color(
            red: a.red + (b.red - a.red) * t,
            green: a.green + (b.green - a.green) * t,
            blue: a.blue + (b.blue - a.blue) * t
        )
    }

    private static func lighten(_ hex: UInt32, by amount: Double) -> UInt32 {
        func channel(_ shift: UInt32) -> UInt32 {
            let value = Double((hex >> shift) & 0xFF)
            return UInt32(min(255, max(0, (value + (255 - value) * amount).rounded())))
        }
        return (channel(16) << 16) | (channel(8) << 8) | channel(0)
    }
}

extension VoiceType {
    /// One ink per common type, metallic inks for the rare tier and two-ink prints for the very rare.
    /// Drafts from `design/voice-types.md`.
    var ink: Ink {
        switch self {
        case .storyteller: return Ink(day: 0x1C2A4A, night: 0x5B9BF0)   // navy
        case .velvet: return Ink(day: 0x5A2A55, night: 0xD98BE0)        // plum
        case .anchor: return Ink(day: 0x1F5A45, night: 0x3FDCA0)        // forest green
        case .sage: return Ink(day: 0x3F5670, night: 0x9CC3E6)          // slate blue
        case .spark: return Ink(day: 0xC63A1F, night: 0xFF7F5C)         // vermilion
        case .firecracker: return Ink(day: 0xC2256B, night: 0xFF6FAE)   // hot pink
        case .navigator: return Ink(day: 0x0F6B6E, night: 0x4FD8D6)     // teal
        case .diplomat: return Ink(day: 0x94650F, night: 0xF0C060)      // ochre
        case .auctioneer: return Ink(day: 0x9C4F21, night: 0xF0A070)    // copper
        case .metronome: return Ink(day: 0x4A4F57, night: 0xCFD6DE)     // graphite silver
        case .rollercoaster: return Ink(day: 0x6F4E1E, night: 0xE0B06A) // bronze
        case .sphinx: return Ink(day: 0x7D6820, night: 0xE6CF7A)        // brass
        case .siren: return Ink(day: 0x0F7A6C, dayEdge: 0xA87A12, night: 0x5FF0D0, nightEdge: 0xFFD36A)   // sea-green over gold
        case .oracle: return Ink(day: 0x9A7212, dayEdge: 0x1A1712, night: 0xFFC94A, nightEdge: 0xFFF1C2)  // gold and black
        case .phoenix: return Ink(day: 0xB92F1A, dayEdge: 0xA87A12, night: 0xFF6A4A, nightEdge: 0xFFD36A) // ember red into gold
        case .kraken: return Ink(day: 0x0D3B66, dayEdge: 0x101418, night: 0x4AA8FF, nightEdge: 0xC4D4E6)  // deep sea blue and black
        }
    }
}
