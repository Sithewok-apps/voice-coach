import SwiftUI
import UIKit

/// The stage: deep indigo with a soft violet glow. `glow` is the colour at the centre of the
/// light and `centerY` is how far down the screen it sits (0 top, 1 bottom).
struct StageBackground: View {
    var glow: Color = Theme.glow
    var centerY: CGFloat = 0.3

    var body: some View {
        GeometryReader { geometry in
            RadialGradient(
                colors: [glow, Theme.nerve.background],
                center: UnitPoint(x: 0.5, y: centerY),
                startRadius: 0,
                endRadius: max(geometry.size.width, geometry.size.height) * 0.62
            )
        }
        .background(Theme.nerve.background)
        .accessibilityHidden(true)
    }
}

/// A thin straight hairline.
struct Rule: View {
    var color: Color = Theme.nerve.hairline
    var thickness: CGFloat = 1

    var body: some View {
        Capsule()
            .fill(color)
            .frame(height: thickness)
            .accessibilityHidden(true)
    }
}

extension View {
    /// The stage behind a screen, under the safe areas too.
    func stageBackground(glow: Color = Theme.glow, centerY: CGFloat = 0.3) -> some View {
        background { StageBackground(glow: glow, centerY: centerY).ignoresSafeArea() }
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
        let background = Theme.uiColor(0x0B0918)

        let item = UITabBarItemAppearance()
        let offset = UIOffset(horizontal: 0, vertical: -12)
        let normal: [NSAttributedString.Key: Any] = [
            .font: Theme.uiFont(Theme.FontName.label, size: 11),
            .foregroundColor: Theme.uiColor(0xA59FC0),
            .kern: 2.5
        ]
        let selected: [NSAttributedString.Key: Any] = [
            .font: Theme.uiFont(Theme.FontName.labelBold, size: 11),
            .foregroundColor: Theme.uiColor(0xFF8FD6),
            .kern: 2.5
        ]
        item.normal.titleTextAttributes = normal
        item.selected.titleTextAttributes = selected
        item.normal.titlePositionAdjustment = offset
        item.selected.titlePositionAdjustment = offset

        let tabBar = UITabBarAppearance()
        tabBar.configureWithOpaqueBackground()
        tabBar.backgroundColor = background
        tabBar.shadowColor = Theme.uiColor(0x27223F)
        tabBar.stackedLayoutAppearance = item
        tabBar.inlineLayoutAppearance = item
        tabBar.compactInlineLayoutAppearance = item
        UITabBar.appearance().standardAppearance = tabBar
        UITabBar.appearance().scrollEdgeAppearance = tabBar

        // Clear while the page is at the top, the stage colour once content scrolls underneath.
        let title = Theme.uiColor(0xF4EFE6)
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: Theme.uiFont(Theme.FontName.display, size: 18),
            .foregroundColor: title
        ]
        let largeTitleAttributes: [NSAttributedString.Key: Any] = [
            .font: Theme.uiFont(Theme.FontName.display, size: 34),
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
