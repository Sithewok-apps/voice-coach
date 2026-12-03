import SwiftUI

/// The main action: a solid square block with wide heavy capitals.
/// It takes its colours from the surface it sits on (amber in the studio, ink on paper).
struct SolidButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        let palette = Theme.palette(for: colorScheme)
        return configuration.label
            .font(Theme.display(15, relativeTo: .headline))
            .textCase(.uppercase)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .foregroundStyle(palette.onAccent)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(palette.accent)
            .contentShape(Rectangle())
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

/// A second action: the same square block, outlined with a 2 pt rule.
struct OutlineButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        let palette = Theme.palette(for: colorScheme)
        return configuration.label
            .font(Theme.display(13, relativeTo: .subheadline))
            .textCase(.uppercase)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .foregroundStyle(palette.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 56)
            .overlay(Rectangle().strokeBorder(palette.rule, lineWidth: 2))
            .contentShape(Rectangle())
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.4)
    }
}

extension ButtonStyle where Self == SolidButtonStyle {
    static var voicePrimary: SolidButtonStyle { SolidButtonStyle() }
}

extension ButtonStyle where Self == OutlineButtonStyle {
    static var voiceQuiet: OutlineButtonStyle { OutlineButtonStyle() }
}

/// Square segments in place of the system segmented control. The chosen one is filled.
struct SquareSwitch<Option: Hashable>: View {
    let options: [Option]
    let title: (Option) -> String
    @Binding var selection: Option
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = Theme.palette(for: colorScheme)
        return HStack(spacing: 0) {
            ForEach(options, id: \.self) { option in
                let chosen = option == selection
                Button {
                    selection = option
                } label: {
                    Text(title(option))
                        .font(Theme.label(12, bold: chosen))
                        .textCase(.uppercase)
                        .tracking(2)
                        .foregroundStyle(chosen ? palette.onAccent : palette.text)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(chosen ? palette.accent : Color.clear)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .overlay(Rectangle().strokeBorder(palette.rule, lineWidth: 2))
    }
}

/// A square card with a thin border. `selected` swaps the border for a 2 pt rule in the accent colour.
struct ThemeCard: ViewModifier {
    let selected: Bool
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let palette = Theme.palette(for: colorScheme)
        return content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surface.opacity(palette.isNight ? 0.85 : 0.7))
            .overlay(Rectangle().strokeBorder(selected ? palette.accent : palette.hairline, lineWidth: selected ? 2 : 1))
    }
}

/// Small letter-spaced monospaced capitals: the label lettering on every screen.
struct CapsLabel: ViewModifier {
    let size: CGFloat
    let tracking: CGFloat
    let bold: Bool
    /// Nil uses the muted colour of the surface.
    let color: Color?
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .font(Theme.label(size, bold: bold))
            .textCase(.uppercase)
            .tracking(tracking)
            .foregroundStyle(color ?? Theme.palette(for: colorScheme).muted)
    }
}

extension View {
    /// Wide, heavy display lettering sized after a system text style. Follows Dynamic Type.
    func displayFont(_ style: Font.TextStyle = .largeTitle) -> some View {
        self.font(Theme.display(Theme.displaySize(style), relativeTo: style))
    }

    /// The same lettering at a fixed size, for art that must not scale (the share card, the stamp).
    func displayFont(size: CGFloat) -> some View {
        self.font(Theme.display(size, fixed: true))
    }

    /// Small letter-spaced capitals for labels, in the muted colour of the surface.
    func capsLabel(size: CGFloat = 12, tracking: CGFloat = 2.5, bold: Bool = false, color: Color? = nil) -> some View {
        modifier(CapsLabel(size: size, tracking: tracking, bold: bold, color: color))
    }

    func themeCard(selected: Bool = false) -> some View {
        modifier(ThemeCard(selected: selected))
    }
}

extension Theme {
    /// Unbounded is much wider than the system font, so each text style gets a smaller point size.
    static func displaySize(_ style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: return 30
        case .title: return 25
        case .title2: return 21
        case .title3: return 18
        case .headline: return 15
        default: return 14
        }
    }
}

/// Label lettering for take numbers, dates and times, as printed on a record sleeve.
enum LabelText {
    private static let dayMonth: DateFormatter = formatter("dd MMM")
    private static let dayMonthYear: DateFormatter = formatter("dd MMM yyyy")

    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter
    }

    /// "Nº 0013"
    static func number(_ number: Int) -> String {
        let digits = String(max(number, 1))
        return "Nº " + String(repeating: "0", count: max(0, 4 - digits.count)) + digits
    }

    /// "03 DEC"
    static func shortDate(_ date: Date) -> String {
        dayMonth.string(from: date).uppercased()
    }

    /// "03 DEC 2026"
    static func longDate(_ date: Date) -> String {
        dayMonthYear.string(from: date).uppercased()
    }

    /// "00:28"
    static func clock(_ seconds: Double) -> String {
        let whole = max(0, Int(seconds.rounded()))
        let minutes = whole / 60
        let rest = whole % 60
        return (minutes < 10 ? "0" : "") + String(minutes) + ":" + (rest < 10 ? "0" : "") + String(rest)
    }
}
