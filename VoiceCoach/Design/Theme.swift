import SwiftUI
import UIKit

/// The colours of the one surface the app has: the dark stage.
struct Palette {
    let background: Color
    /// Cards and panels that sit on the background.
    let surface: Color
    /// Text colours, strongest first. All three pass 4.5:1 on `background`.
    let text: Color
    let soft: Color
    let muted: Color
    /// The outline of secondary buttons and chosen cards (violet).
    let rule: Color
    /// Faint dividers and card borders.
    let hairline: Color
    /// The violet end of the accent gradient; also the plain accent colour.
    let accent: Color
    /// The pink end of the accent gradient; also small highlighted lettering.
    let pink: Color
    /// Lettering on the gradient fill.
    let onAccent: Color
}

/// "The Nerve" look: a deep indigo stage with a violet glow, cream lettering, violet-to-pink
/// accents, a high-contrast serif for headlines, monospaced labels and rounded controls.
/// The app is dark only. Every colour and every font the screens use comes from here.
enum Theme {
    static let nerve = Palette(
        background: rgb(0x0B0918),
        surface: rgb(0x151229),
        text: rgb(0xF4EFE6),
        soft: rgb(0xCFC9E0),
        muted: rgb(0xA59FC0),
        rule: rgb(0x8F6BFF),
        hairline: rgb(0x27223F),
        accent: rgb(0x8F6BFF),
        pink: rgb(0xFF8FD6),
        onAccent: rgb(0x0B0918)
    )

    // The same colours by short names, for plain screens (settings, drills).
    static let background = nerve.background
    static let card = nerve.surface
    static let line = nerve.hairline
    static let ink = nerve.text
    static let soft = nerve.soft
    static let muted = nerve.muted
    static let accent = nerve.accent
    static let pink = nerve.pink
    /// Lettering for problems.
    static let warning = rgb(0xFF9C8A)
    /// Score bars: strong, middling.
    static let good = rgb(0x5FE0B0)
    static let fair = rgb(0xFFC66B)
    /// The violet light at the centre of the stage.
    static let glow = rgb(0x2B1A66)

    /// The accent: violet to pink, left to right. Fills the main button and highlighted headline words.
    static let gradient = LinearGradient(
        colors: [rgb(0x8F6BFF), rgb(0xFF8FD6)],
        startPoint: .leading,
        endPoint: .trailing
    )

    // MARK: Fonts

    /// PostScript names of the bundled fonts (read with `fc-scan`; registered through `UIAppFonts`).
    /// If a font is missing at run time, `Font.custom` falls back to the system font by itself.
    enum FontName {
        static let display = "PlayfairDisplay-Bold"
        static let displaySemibold = "PlayfairDisplay-SemiBold"
        static let displayItalic = "PlayfairDisplay-BoldItalic"
        static let label = "JetBrainsMono-Medium"
        static let labelBold = "JetBrainsMono-Bold"
        static let body = "SpaceGrotesk-Regular"
        static let bodySemibold = "SpaceGrotesk-SemiBold"
    }

    /// Headline serif (Playfair Display): bold, semibold with `heavy` false, bold italic with `italic`.
    /// Scales with Dynamic Type unless `fixed`.
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title, heavy: Bool = true, italic: Bool = false, fixed: Bool = false) -> Font {
        let name = italic ? FontName.displayItalic : (heavy ? FontName.display : FontName.displaySemibold)
        return font(name, size, style, fixed)
    }

    /// Monospaced label lettering (JetBrains Mono), for metadata such as TAKE Nº 0013.
    static func label(_ size: CGFloat = 12, relativeTo style: Font.TextStyle = .caption, bold: Bool = false, fixed: Bool = false) -> Font {
        font(bold ? FontName.labelBold : FontName.label, size, style, fixed)
    }

    /// Reading text (Space Grotesk).
    static func body(_ size: CGFloat = 17, relativeTo style: Font.TextStyle = .body, semibold: Bool = false, fixed: Bool = false) -> Font {
        font(semibold ? FontName.bodySemibold : FontName.body, size, style, fixed)
    }

    private static func font(_ name: String, _ size: CGFloat, _ style: Font.TextStyle, _ fixed: Bool) -> Font {
        fixed ? Font.custom(name, fixedSize: size) : Font.custom(name, size: size, relativeTo: style)
    }

    /// The matching UIKit font, for the tab bar and navigation bar.
    static func uiFont(_ name: String, size: CGFloat) -> UIFont {
        UIFont(name: name, size: size) ?? UIFont.systemFont(ofSize: size, weight: .semibold)
    }

    // MARK: Colour helpers

    static func rgb(_ hex: UInt32) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    static func uiColor(_ hex: UInt32) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }

    /// The colour `t` of the way from `first` to `second` (0...1).
    static func mix(_ first: UInt32, _ second: UInt32, _ t: Double) -> Color {
        let share = min(max(t, 0), 1)
        func channel(_ shift: UInt32) -> Double {
            let a = Double((first >> shift) & 0xFF) / 255
            let b = Double((second >> shift) & 0xFF) / 255
            return a + (b - a) * share
        }
        return Color(red: channel(16), green: channel(8), blue: channel(0))
    }
}
