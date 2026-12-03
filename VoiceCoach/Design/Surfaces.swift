import SwiftUI
import UIKit

/// Paper grain: one small noise image, generated once and tiled over paper surfaces.
enum PaperGrain {
    /// 128 × 128 pixels of brown specks at varying strength. A fixed sequence, so it never changes.
    /// Nil only if Core Graphics refuses to build the image, in which case paper is simply flat.
    static let image: CGImage? = {
        let side = 128
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        var state: UInt32 = 7
        for index in 0..<(side * side) {
            state = state &* 1_664_525 &+ 1_013_904_223
            let strength = Double((state >> 24) & 0xFF) / 255
            let alpha = 0.5 * strength * strength
            // Premultiplied RGBA of the mockup's speck colour (0.2, 0.16, 0.1).
            pixels[index * 4] = UInt8(0.2 * alpha * 255)
            pixels[index * 4 + 1] = UInt8(0.16 * alpha * 255)
            pixels[index * 4 + 2] = UInt8(0.1 * alpha * 255)
            pixels[index * 4 + 3] = UInt8(alpha * 255)
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: side,
            height: side,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }()
}

/// Cream paper with a light grain. Used behind day prints and on print cards.
struct PaperBackground: View {
    var color: Color = Theme.paper.background

    var body: some View {
        ZStack {
            color
            if let grain = PaperGrain.image {
                Image(decorative: grain, scale: 2)
                    .resizable(resizingMode: .tile)
                    .opacity(0.5)
                    .blendMode(.multiply)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The studio: warm black with a soft glow. `glow` is the colour at the centre of the light and
/// `centerY` is how far down the screen it sits (0 top, 1 bottom).
struct StudioBackground: View {
    var glow: Color = Theme.amberGlow
    var centerY: CGFloat = 0.36

    var body: some View {
        GeometryReader { geometry in
            RadialGradient(
                colors: [glow, Theme.studio.background],
                center: UnitPoint(x: 0.5, y: centerY),
                startRadius: 0,
                endRadius: max(geometry.size.width, geometry.size.height) * 0.6
            )
        }
        .background(Theme.studio.background)
        .accessibilityHidden(true)
    }
}

/// The page behind a screen that follows the phone's appearance: paper by day, the studio by night.
struct PageBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    /// The night glow. Print screens pass the take's own ink.
    var glow: Color = Theme.amberGlow

    var body: some View {
        Group {
            if colorScheme == .dark {
                StudioBackground(glow: glow)
            } else {
                PaperBackground()
            }
        }
        .ignoresSafeArea()
    }
}

/// A thin straight rule.
struct Rule: View {
    var color: Color
    var thickness: CGFloat = 2

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: thickness)
            .accessibilityHidden(true)
    }
}

extension View {
    /// The dark studio behind a screen, under the safe areas too.
    func studioBackground(glow: Color = Theme.amberGlow, centerY: CGFloat = 0.36) -> some View {
        background { StudioBackground(glow: glow, centerY: centerY).ignoresSafeArea() }
    }

    /// Paper by day, the studio by night.
    func pageBackground(glow: Color = Theme.amberGlow) -> some View {
        background { PageBackground(glow: glow) }
    }
}

/// App-wide UIKit chrome: the tab bar's label lettering and the navigation bar titles.
enum Chrome {
    @MainActor private static var applied = false

    /// Safe to call more than once; only the first call does anything.
    @MainActor
    static func apply() {
        guard !applied else { return }
        applied = true
        let background = Theme.dynamicUIColor(light: 0xEFE7D6, dark: 0x0E0D0B)

        let item = UITabBarItemAppearance()
        let offset = UIOffset(horizontal: 0, vertical: -12)
        let normal: [NSAttributedString.Key: Any] = [
            .font: Theme.uiFont(Theme.FontName.label, size: 11),
            .kern: 2.5
        ]
        let selected: [NSAttributedString.Key: Any] = [
            .font: Theme.uiFont(Theme.FontName.labelBold, size: 11),
            .kern: 2.5
        ]
        item.normal.titleTextAttributes = normal
        item.selected.titleTextAttributes = selected
        item.normal.titlePositionAdjustment = offset
        item.selected.titlePositionAdjustment = offset

        let tabBar = UITabBarAppearance()
        tabBar.configureWithOpaqueBackground()
        tabBar.backgroundColor = background
        tabBar.stackedLayoutAppearance = item
        tabBar.inlineLayoutAppearance = item
        tabBar.compactInlineLayoutAppearance = item
        UITabBar.appearance().standardAppearance = tabBar
        UITabBar.appearance().scrollEdgeAppearance = tabBar

        // Clear while the page is at the top, the page colour once content scrolls underneath.
        let title = Theme.dynamicUIColor(light: 0x1C2A4A, dark: 0xF1E9D8)
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: Theme.uiFont(Theme.FontName.display, size: 14),
            .foregroundColor: title
        ]
        let largeTitleAttributes: [NSAttributedString.Key: Any] = [
            .font: Theme.uiFont(Theme.FontName.display, size: 28),
            .foregroundColor: title
        ]
        let resting = UINavigationBarAppearance()
        resting.configureWithTransparentBackground()
        resting.titleTextAttributes = titleAttributes
        resting.largeTitleTextAttributes = largeTitleAttributes
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithOpaqueBackground()
        scrolled.backgroundColor = background
        scrolled.shadowColor = UIColor.clear
        scrolled.titleTextAttributes = titleAttributes
        scrolled.largeTitleTextAttributes = largeTitleAttributes
        UINavigationBar.appearance().standardAppearance = scrolled
        UINavigationBar.appearance().compactAppearance = scrolled
        UINavigationBar.appearance().scrollEdgeAppearance = resting
    }
}
