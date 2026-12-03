import SwiftUI

/// The Settings section for the recordings kept on this iPhone: how many there are, a one-line
/// privacy note and "Delete all recordings". Prints, words and scores are not touched.
@MainActor
struct RecordingsSettings: View {
    @State private var count = 0
    @State private var confirming = false

    private var countLine: String {
        count == 1 ? "1 recording" : "\(count) recordings"
    }

    var body: some View {
        Section("Recordings") {
            LabeledContent("On this iPhone", value: countLine)
                .onAppear { count = TakeAudio.count() }
            Button("Delete all recordings") { confirming = true }
                .foregroundStyle(count == 0 ? Theme.muted : Theme.warning)
                .disabled(count == 0)
                .confirmationDialog("Delete all recordings?", isPresented: $confirming, titleVisibility: .visible) {
                    Button("Delete \(countLine)", role: .destructive) {
                        TakeAudio.deleteAll()
                        count = TakeAudio.count()
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This removes the sound of every take from this iPhone, including your first one. Your prints, words and scores stay. It can't be undone.")
                }
            Text("Recordings stay on this iPhone and are never uploaded. The app keeps your first take and your latest \(TakeAudio.keepLatest).")
                .font(Theme.body(14, relativeTo: .footnote))
                .foregroundStyle(Theme.soft)
        }
        .listRowBackground(Theme.card)
    }
}
