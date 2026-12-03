import SwiftUI
import UIKit

/// One set of colours for a surface: the dark studio or the paper a print is pressed on.
struct Palette {
    let isNight: Bool
    let background: Color
    /// Cards and panels that sit on the background.
    let surface: Color
    /// Text colours, strongest first. All three pass 4.5:1 on `background`.
    let text: Color
    let soft: Color
    let muted: Color
    /// The 2 pt rules round tables, cards and outlined buttons.
    let rule: Color
    /// Faint dividers.
    let hairline: Color
    /// The solid button, and the lettering on it.
    let accent: Color
    let onAccent: Color
    /// Record red for shapes (the stop square, the stamp on paper).
    let red: Color
    /// Record red adjusted so small lettering passes 4.5:1 on `background`.
    let redText: Color
}

/// The "your voice, pressed" look: a dark recording studio and warm paper, ink and record red,
/// wide heavy lettering, monospaced labels, square controls and thin rules.
/// Every colour and every font the screens use comes from here.
enum Theme {
    /// The dark studio: warm black, cream lettering, amber light.
    static let studio = Palette(
        isNight: true,
        background: rgb(0x0E0D0B),
        surface: rgb(0x17150F),
        text: rgb(0xF1E9D8),
        soft: rgb(0xB9B1A2),
        muted: rgb(0x8D8679),
        rule: rgb(0xF1E9D8),
        hairline: rgb(0x2A2722),
        accent: rgb(0xFFB347),
        onAccent: rgb(0x0E0D0B),
        red: rgb(0xC8402F),
        redText: rgb(0xE8604C)
    )

    /// Paper: cream stock, navy ink.
    static let paper = Palette(
        isNight: false,
        background: rgb(0xEFE7D6),
        surface: rgb(0xF6F0E2),
        text: rgb(0x1C2A4A),
        soft: rgb(0x3C4458),
        muted: rgb(0x6D6654),
        rule: rgb(0x1C2A4A),
        hairline: rgb(0xCFC5AE),
        accent: rgb(0x1C2A4A),
        onAccent: rgb(0xEFE7D6),
        red: rgb(0xC8402F),
        redText: rgb(0xB03524)
    )

    static func palette(for scheme: ColorScheme) -> Palette {
        scheme == .dark ? studio : paper
    }

    // Colours that follow the phone's appearance by themselves, for plain screens (settings, drills).
    static let background = dynamic(light: 0xEFE7D6, dark: 0x0E0D0B)
    static let card = dynamic(light: 0xF6F0E2, dark: 0x17150F)
    static let line = dynamic(light: 0xCFC5AE, dark: 0x2A2722)
    static let ink = dynamic(light: 0x1C2A4A, dark: 0xF1E9D8)
    static let soft = dynamic(light: 0x3C4458, dark: 0xB9B1A2)
    static let muted = dynamic(light: 0x6D6654, dark: 0x8D8679)
    static let accent = dynamic(light: 0x1C2A4A, dark: 0xFFB347)
    /// Red lettering for problems.
    static let warning = dynamic(light: 0xB03524, dark: 0xE8604C)
    /// Score bars: strong, middling.
    static let good = dynamic(light: 0x1F5A45, dark: 0x4FE0A8)
    static let fair = dynamic(light: 0x9A6A14, dark: 0xFFB347)

    /// Record red, the same on every surface.
    static let recordRed = rgb(0xC8402F)
    /// The warm centre of the studio's glow.
    static let amberGlow = rgb(0x3A1D0A)

    // MARK: Fonts

    /// PostScript names of the bundled fonts (read with `fc-scan`; registered through `UIAppFonts`).
    /// If a font is missing at run time, `Font.custom` falls back to the system font by itself.
    enum FontName {
        static let display = "Unbounded-ExtraBold"
        static let displayMedium = "Unbounded-Medium"
        static let label = "JetBrainsMono-Medium"
        static let labelBold = "JetBrainsMono-Bold"
        static let body = "SpaceGrotesk-Regular"
        static let bodySemibold = "SpaceGrotesk-SemiBold"
    }

    /// Wide display lettering (Unbounded). Scales with Dynamic Type unless `fixed`.
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title, heavy: Bool = true, fixed: Bool = false) -> Font {
        font(heavy ? FontName.display : FontName.displayMedium, size, style, fixed)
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

    static func dynamicUIColor(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .dark ? uiColor(dark) : uiColor(light)
        }
    }

    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: dynamicUIColor(light: light, dark: dark))
    }

    /// A colour from hue (degrees), saturation and lightness (0...1), as the mockups specify them.
    static func hsl(_ hue: Double, _ saturation: Double, _ lightness: Double) -> Color {
        let brightness = lightness + saturation * min(lightness, 1 - lightness)
        let hsbSaturation = brightness > 0 ? 2 * (1 - lightness / brightness) : 0
        let turns = (hue.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) / 360
        return Color(hue: turns, saturation: min(max(hsbSaturation, 0), 1), brightness: min(max(brightness, 0), 1))
    }

    /// The phone's own appearance setting, even where a screen is being shown dark on purpose.
    /// (`UIScreen.main` is deprecated but is the one place that isn't affected by a window's override.)
    @MainActor
    static func systemScheme() -> ColorScheme {
        UIScreen.main.traitCollection.userInterfaceStyle == .dark ? .dark : .light
    }
}
