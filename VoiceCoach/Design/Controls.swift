import SwiftUI

/// The main action: a pill filled with the violet-to-pink gradient, dark lettering.
struct SolidButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.body(18, relativeTo: .headline, semibold: true))
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .foregroundStyle(Theme.nerve.onAccent)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(Theme.gradient, in: Capsule())
            .contentShape(Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

/// A second action: the same pill, outlined in violet.
struct OutlineButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.body(17, relativeTo: .subheadline, semibold: true))
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
            .foregroundStyle(Theme.nerve.text)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 58)
            .overlay(Capsule().strokeBorder(Theme.nerve.rule, lineWidth: 2))
            .contentShape(Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.4)
    }
}

extension ButtonStyle where Self == SolidButtonStyle {
    static var voicePrimary: SolidButtonStyle { SolidButtonStyle() }
}

extension ButtonStyle where Self == OutlineButtonStyle {
    static var voiceQuiet: OutlineButtonStyle { OutlineButtonStyle() }
}

/// Pill segments in place of the system segmented control. The chosen one is filled.
struct PillSwitch<Option: Hashable>: View {
    let options: [Option]
    let title: (Option) -> String
    @Binding var selection: Option

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { option in
                let chosen = option == selection
                Button {
                    selection = option
                } label: {
                    Text(title(option))
                        .font(Theme.label(12, bold: chosen))
                        .textCase(.uppercase)
                        .tracking(2)
                        .foregroundStyle(chosen ? Theme.nerve.onAccent : Theme.nerve.soft)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(chosen ? Theme.nerve.accent : Color.clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .padding(4)
        .overlay(Capsule().strokeBorder(Theme.nerve.hairline, lineWidth: 1))
    }
}

/// A rounded card with a hairline border. `selected` swaps the border for a violet outline.
struct ThemeCard: ViewModifier {
    static let radius: CGFloat = 20
    let selected: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        return content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.nerve.surface.opacity(0.85), in: shape)
            .overlay(shape.strokeBorder(selected ? Theme.nerve.rule : Theme.nerve.hairline, lineWidth: selected ? 2 : 1))
    }
}

/// Small letter-spaced monospaced capitals: the label lettering on every screen.
struct CapsLabel: ViewModifier {
    let size: CGFloat
    let tracking: CGFloat
    let bold: Bool
    /// Nil uses the muted lilac.
    let color: Color?

    func body(content: Content) -> some View {
        content
            .font(Theme.label(size, bold: bold))
            .textCase(.uppercase)
            .tracking(tracking)
            .foregroundStyle(color ?? Theme.nerve.muted)
    }
}

extension View {
    /// Headline serif sized after a system text style. Follows Dynamic Type.
    func displayFont(_ style: Font.TextStyle = .largeTitle) -> some View {
        self.font(Theme.display(Theme.displaySize(style), relativeTo: style))
    }

    /// The same lettering at a fixed size, for art that must not scale (the share card).
    func displayFont(size: CGFloat) -> some View {
        self.font(Theme.display(size, fixed: true))
    }

    /// Small letter-spaced capitals for labels, in the muted lilac unless a colour is given.
    func capsLabel(size: CGFloat = 12, tracking: CGFloat = 2.5, bold: Bool = false, color: Color? = nil) -> some View {
        modifier(CapsLabel(size: size, tracking: tracking, bold: bold, color: color))
    }

    func themeCard(selected: Bool = false) -> some View {
        modifier(ThemeCard(selected: selected))
    }
}

extension Theme {
    /// Point sizes of the headline serif for each text style.
    static func displaySize(_ style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: return 38
        case .title: return 31
        case .title2: return 25
        case .title3: return 21
        case .headline: return 18
        default: return 16
        }
    }
}

/// Label lettering for take numbers, dates and times, in the mono label face.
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
