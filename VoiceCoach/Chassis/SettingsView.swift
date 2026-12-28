import SwiftUI

/// The links every settings screen needs.
struct LegalLinks {
    let privacy: URL
    let terms: URL
    let support: URL
}

/// Generic settings screen: an optional section from the app, then the legal and support links.
/// The app is bought once from the App Store, so there is nothing to buy or restore in here.
@MainActor
struct SettingsView: View {
    let links: LegalLinks
    /// A section the app adds above the links (for example, its stored data).
    var extra: AnyView? = nil

    /// "1.0 (17)": the version, then the build number, so a tester can tell which build is installed.
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? ""
        guard let build = info?["CFBundleVersion"] as? String, !build.isEmpty else { return short }
        return "\(short) (\(build))"
    }

    var body: some View {
        Form {
            if let extra { extra }
            Section("About") {
                Link("Privacy Policy", destination: links.privacy)
                Link("Terms of Use", destination: links.terms)
                Link("Support", destination: links.support)
                LabeledContent("Version", value: version)
            }
            .listRowBackground(Theme.card)
        }
        .font(Theme.body(17))
        .foregroundStyle(Theme.ink)
        .tint(Theme.accent)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
    }
}
