import SwiftUI

/// The app's Settings, as a sheet with its own title bar and Close. Opened by the gear at the top
/// right of every tab and by the "Open Settings" links next to lines that mention Settings.
@MainActor
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            SettingsView(links: AppConfig.links, extra: AnyView(Group { RecordingsSettings(); CardNameSettings() }))
                .navigationTitle("Settings")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() } }
                }
        }
    }
}

/// The gear at the top right of every tab. Every gear opens the same Settings.
@MainActor
struct SettingsGear: View {
    var color: Color = Theme.nerve.muted
    @State private var open = false

    var body: some View {
        Button {
            open = true
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(color)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Settings")
        .sheet(isPresented: $open) { SettingsSheet() }
    }
}

/// "Open Settings": the app's own Settings, for lines such as "You can delete recordings in Settings".
/// The phone's settings are always called "iPhone Settings", so the two never share a name.
@MainActor
struct OpenSettingsLink: View {
    var color: Color = Theme.pink
    @State private var open = false

    var body: some View {
        Button("Open Settings") { open = true }
            .font(Theme.body(13, relativeTo: .footnote, semibold: true))
            .foregroundStyle(color)
            .sheet(isPresented: $open) { SettingsSheet() }
    }
}
