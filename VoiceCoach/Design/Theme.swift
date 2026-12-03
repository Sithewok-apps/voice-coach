import SwiftUI

/// The "Voiceprint" look: near-black indigo, glowing colour, wide heavy lettering, letter-spaced caps.
/// Every colour, gradient and control style the screens share lives here.
enum Theme {
    static let background = rgb(0x0B0A14)
    /// The centre of the soft purple glow behind the first-impression screens.
    static let glow = rgb(0x2A1B5C)
    static let card = rgb(0x14122A)
    /// Thin borders around cards and chips.
    static let line = rgb(0x2C2750)

    /// Text colours, brightest first. All three pass 7:1 contrast on `background`.
    static let ink = rgb(0xF4F1FF)
    static let soft = rgb(0xCFC9EE)
    static let muted = rgb(0x9D95C9)

    static let coral = rgb(0xFF7A59)
    static let pink = rgb(0xFF2E93)
    static let cyan = rgb(0x5BE7FF)
    static let blue = rgb(0x5B5BFF)
    static let yellow = rgb(0xFFF38A)
    static let orange = rgb(0xFF9D2E)
    static let lilac = rgb(0xB9A8FF)

    /// The three glowing gradients of the voiceprint layers (centre colour first).
    static let warm: [Color] = [coral, pink]
    static let cool: [Color] = [cyan, blue]
    static let sun: [Color] = [yellow, orange]

    /// The main button: coral to pink to blue, left to right.
    static let pill = LinearGradient(
        stops: [
            Gradient.Stop(color: coral, location: 0),
            Gradient.Stop(color: pink, location: 0.55),
            Gradient.Stop(color: blue, location: 1)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    static func rgb(_ hex: UInt32) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// One fixed colour per sub-score, so a metric always looks the same.
    static func color(for metric: Metric) -> Color {
        switch metric {
        case .pace: return cyan
        case .fillers: return pink
        case .expression: return orange
        case .steadiness: return lilac
        case .clarity: return yellow
        }
    }
}

/// The dark indigo page with a soft radial purple glow in the upper half.
struct GlowBackground: View {
    var body: some View {
        GeometryReader { geometry in
            RadialGradient(
                colors: [Theme.glow, Theme.background],
                center: UnitPoint(x: 0.5, y: 0.36),
                startRadius: 0,
                endRadius: max(geometry.size.width, geometry.size.height) * 0.62
            )
        }
        .background(Theme.background)
        .ignoresSafeArea()
    }
}

/// The main action: a gradient pill with wide heavy lettering.
struct PrimaryPillStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .default, weight: .heavy))
            .fontWidth(.expanded)
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.white)
            .shadow(color: Color.black.opacity(0.35), radius: 2, x: 0, y: 1)
            .padding(.horizontal, 22)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Theme.pill, in: Capsule())
            .contentShape(Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// A quiet second action: lilac text in a thin outlined pill.
struct QuietPillStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.lilac)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
            .contentShape(Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.4)
    }
}

extension ButtonStyle where Self == PrimaryPillStyle {
    static var voicePrimary: PrimaryPillStyle { PrimaryPillStyle() }
}

extension ButtonStyle where Self == QuietPillStyle {
    static var voiceQuiet: QuietPillStyle { QuietPillStyle() }
}

/// A dark card with a thin border. `selected` swaps the border for a bright one.
struct ThemeCard: ViewModifier {
    let selected: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card.opacity(0.78), in: shape)
            .overlay(shape.stroke(selected ? Theme.pink : Theme.line, lineWidth: selected ? 2 : 1))
    }
}

extension View {
    /// Wide, heavy display lettering (the system font, expanded). Follows Dynamic Type.
    func displayFont(_ style: Font.TextStyle = .largeTitle) -> some View {
        self.font(.system(style, design: .default, weight: .black))
            .fontWidth(.expanded)
    }

    /// The same lettering at a fixed size, for art that must not scale (the share card, the score disc).
    func displayFont(size: CGFloat) -> some View {
        self.font(.system(size: size, weight: .black))
            .fontWidth(.expanded)
    }

    /// Small letter-spaced capitals for labels.
    func capsLabel(tracking: CGFloat = 2.5) -> some View {
        self.font(.caption.weight(.medium))
            .monospaced()
            .textCase(.uppercase)
            .tracking(tracking)
            .foregroundStyle(Theme.muted)
    }

    func themeCard(selected: Bool = false) -> some View {
        modifier(ThemeCard(selected: selected))
    }

    /// Puts the glowing page behind a screen, under the safe areas too.
    func glowBackground() -> some View {
        background { GlowBackground() }
    }
}
