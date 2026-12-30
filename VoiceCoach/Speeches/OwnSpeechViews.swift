import SwiftUI

/// The way in from the Library: the user's own speeches, above the collections.
struct OwnSpeechesCard: View {
    let count: Int
    let palette: Palette

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "text.quote")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.gradient)
                .frame(width: 76, height: 76)
                .background(palette.surface.opacity(0.85), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text("Your own").capsLabel(size: 10, tracking: 2, color: palette.muted)
                Text("Your speeches")
                    .font(Theme.display(17, relativeTo: .title3))
                    .foregroundStyle(palette.text)
                Text("Paste in a toast, a talk or a pitch and rehearse it in front of any audience. It stays on this iPhone.")
                    .font(Theme.body(15, relativeTo: .subheadline))
                    .foregroundStyle(palette.soft)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Text(count == 0 ? "Add your first" : (count == 1 ? "1 speech" : "\(count) speeches"))
                        .capsLabel(size: 11, tracking: 1.5, bold: true, color: palette.text)
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.right").font(.footnote).foregroundStyle(palette.muted).accessibilityHidden(true)
                }
                .padding(.top, 2)
            }
        }
        .themeCard(selected: true)
        .contentShape(RoundedRectangle(cornerRadius: ThemeCard.radius, style: .continuous))
    }
}

/// A take of an own speech, as the full-screen recording flow needs it.
struct SpeechLaunch: Identifiable {
    let id = UUID()
    let piece: Piece
    var fade: ScriptFade = .full
    var audience: Audience? = nil
}

/// The list of the user's own speeches, with a button to add one.
@MainActor
struct OwnSpeechesView: View {
    @EnvironmentObject private var store: OwnSpeechStore
    @EnvironmentObject private var history: HistoryStore
    @State private var editing: OwnSpeech?

    private var palette: Palette { Theme.nerve }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Your speeches")
                    .displayFont(.title)
                    .foregroundStyle(palette.text)
                    .accessibilityAddTraits(.isHeader)
                Text("Type or paste the words you will really say. Rehearse them with the whole script, then learn them by heart as the script fades. The text stays on this iPhone and is never sent anywhere.")
                    .font(Theme.body(17))
                    .foregroundStyle(palette.soft)
                Button {
                    editing = OwnSpeech(id: UUID(), title: "", text: "", target: nil, day: nil, created: Date(), updated: Date())
                } label: {
                    Label("New speech", systemImage: "plus")
                }
                .buttonStyle(.voicePrimary)
                if store.saveFailed {
                    Text("Your speeches couldn't be saved to this iPhone's storage.")
                        .font(Theme.body(13, relativeTo: .footnote))
                        .foregroundStyle(Theme.warning)
                }
                ForEach(store.speeches) { speech in
                    NavigationLink {
                        OwnSpeechDetail(speechID: speech.id)
                    } label: {
                        row(speech)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .stageBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .sheet(item: $editing) { speech in
            OwnSpeechEditor(speech: speech, isNew: true)
        }
    }

    private func row(_ speech: OwnSpeech) -> some View {
        let takes = history.entries.filter { $0.piece == speech.pieceID }
        var parts = ["\(speech.wordCount) words"]
        if let target = speech.target { parts.append("target \(TargetTime.clock(target))") }
        parts.append(takes.isEmpty ? "no takes yet" : (takes.count == 1 ? "1 take" : "\(takes.count) takes"))
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(speech.title)
                    .font(Theme.body(17, semibold: true))
                    .foregroundStyle(palette.text)
                    .multilineTextAlignment(.leading)
                Text(parts.joined(separator: " · ")).capsLabel(size: 10.5, tracking: 1.2, color: palette.muted)
                if let step = SpeechDayStep.today(for: speech.day) {
                    Text("Speech day · \(step.countdown)").capsLabel(size: 10.5, tracking: 1.2, bold: true, color: palette.pink)
                }
            }
            Spacer(minLength: 8)
            Image(systemName: "arrow.right").font(.footnote).foregroundStyle(palette.muted).accessibilityHidden(true)
        }
        .padding(.vertical, 10)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// One speech: today's step when a date is set, rehearsing with the script fading, and progress.
@MainActor
struct OwnSpeechDetail: View {
    let speechID: UUID

    @EnvironmentObject private var store: OwnSpeechStore
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("speechFade") private var fadeName = ScriptFade.full.rawValue
    @State private var launch: SpeechLaunch?
    @State private var editing: OwnSpeech?

    private var palette: Palette { Theme.nerve }
    private var speech: OwnSpeech? { store.speeches.first { $0.id == speechID } }
    private var fade: Binding<ScriptFade> {
        Binding(get: { ScriptFade(rawValue: fadeName) ?? .full }, set: { fadeName = $0.rawValue })
    }

    var body: some View {
        Group {
            if let speech {
                content(speech)
            } else {
                // Deleted from the editor: the page goes once the editor has closed (onDismiss).
                Color.clear
            }
        }
        .stageBackground()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { editing = speech }
                    .disabled(speech == nil)
            }
        }
        .sheet(item: $editing, onDismiss: {
            // Going back while the editor is still closing can be dropped: wait until it has gone.
            if speech == nil { dismiss() }
        }) { speech in
            OwnSpeechEditor(speech: speech, isNew: false)
        }
        .fullScreenCover(item: $launch) { launch in
            CheckFlowView(piece: launch.piece, fade: launch.fade, audience: launch.audience)
        }
    }

    private func content(_ speech: OwnSpeech) -> some View {
        let takes = history.entries.filter { $0.piece == speech.pieceID }
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(speech.title)
                        .displayFont(.title)
                        .foregroundStyle(palette.text)
                        .accessibilityAddTraits(.isHeader)
                    Text(facts(speech)).capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                }
                if speech.day != nil { plan(speech, takes: takes) }
                rehearse(speech)
                if takes.count >= 2 {
                    SpeechProgressCard(progress: SpeechProgress(takes: takes, target: speech.target), count: takes.count, palette: palette)
                } else if !takes.isEmpty {
                    progress(speech, takes: takes)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("The script").capsLabel(bold: true, color: palette.soft)
                    Text(speech.text)
                        .font(Theme.body(17))
                        .lineSpacing(5)
                        .foregroundStyle(palette.text)
                        .textSelection(.enabled)
                }
                .themeCard()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
        }
    }

    private func facts(_ speech: OwnSpeech) -> String {
        var parts = ["\(speech.wordCount) words", "about \(TargetTime.clock(speech.easySeconds)) at an easy pace"]
        if let target = speech.target { parts.append("target \(TargetTime.clock(target))") }
        return parts.joined(separator: " · ")
    }

    /// "I have a speech on Friday": today's step, getting tougher as the day nears.
    @ViewBuilder
    private func plan(_ speech: OwnSpeech, takes: [HistoryEntry]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let step = SpeechDayStep.today(for: speech.day) {
                let doneToday = takes.contains { Calendar.current.isDateInToday($0.date) }
                Text("Speech day · \(step.countdown)").capsLabel(bold: true, color: palette.pink)
                Text("Today: \(step.title)")
                    .font(Theme.display(22, relativeTo: .title3))
                    .foregroundStyle(palette.text)
                Text(step.detail)
                    .font(Theme.body(16))
                    .foregroundStyle(palette.soft)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(step.fade.title) · \(step.audience.title)").capsLabel(size: 11, tracking: 1.5, color: palette.muted)
                if doneToday {
                    Label("Done for today", systemImage: "checkmark.circle.fill")
                        .font(Theme.body(15, semibold: true))
                        .foregroundStyle(Theme.good)
                }
                Button(doneToday ? "Go again" : "Start today's practice") {
                    launch = SpeechLaunch(piece: speech.piece, fade: step.fade, audience: step.audience)
                }
                .buttonStyle(.voicePrimary)
            } else {
                Text("Speech day has passed").capsLabel(bold: true, color: palette.pink)
                Text("Hope it went well. Set a new date in Edit to plan for the next one.")
                    .font(Theme.body(16))
                    .foregroundStyle(palette.soft)
            }
        }
        .themeCard(selected: true)
    }

    private func rehearse(_ speech: OwnSpeech) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rehearse").capsLabel(bold: true, color: palette.soft)
            Text("Learn it by heart: start with the full script, then hide more of it each time.")
                .font(Theme.body(15))
                .foregroundStyle(palette.soft)
                .fixedSize(horizontal: false, vertical: true)
            PillSwitch(options: ScriptFade.allCases, title: { $0.short }, selection: fade)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("How much of the script shows")
            Text(fade.wrappedValue.title).capsLabel(size: 11, tracking: 1.5, color: palette.muted)
            Button {
                launch = SpeechLaunch(piece: speech.piece, fade: fade.wrappedValue)
            } label: {
                Label("Record a take", systemImage: "mic.fill")
            }
            .buttonStyle(.voiceQuiet)
            Text("Pick the audience, including The Room, at the top of the recording screen. Takes can run up to \(TargetTime.clock(Recorder.speechLimit)).")
                .font(Theme.body(13, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
        }
        .themeCard()
    }

    private func progress(_ speech: OwnSpeech, takes: [HistoryEntry]) -> some View {
        let latest = takes.last
        return VStack(alignment: .leading, spacing: 8) {
            Text("Your takes").capsLabel(bold: true, color: palette.soft)
            Text(takes.count == 1 ? "1 take so far" : "\(takes.count) takes so far")
                .font(Theme.body(17, semibold: true))
                .foregroundStyle(palette.text)
            if let latest {
                Text("Latest: score \(latest.total)/100 · \(TargetTime.clock(latest.duration))" + (speech.target.map { " · " + TargetTime.line(duration: latest.duration, target: $0).components(separatedBy: " · ").last! } ?? ""))
                    .font(Theme.body(15))
                    .foregroundStyle(palette.soft)
            }
            Text("Every take is in the Gallery.")
                .font(Theme.body(13, relativeTo: .footnote))
                .foregroundStyle(palette.muted)
        }
        .themeCard()
    }
}

/// Writing or changing a speech: title, text, an optional target length and speech day.
@MainActor
struct OwnSpeechEditor: View {
    @State var speech: OwnSpeech
    let isNew: Bool

    @EnvironmentObject private var store: OwnSpeechStore
    @Environment(\.dismiss) private var dismiss
    @State private var hasTarget = false
    @State private var targetSeconds = 120.0
    @State private var hasDay = false
    @State private var day = Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
    @State private var confirmDelete = false
    @FocusState private var typing: Bool

    init(speech: OwnSpeech, isNew: Bool) {
        _speech = State(initialValue: speech)
        self.isNew = isNew
        _hasTarget = State(initialValue: speech.target != nil)
        _targetSeconds = State(initialValue: speech.target ?? 120)
        _hasDay = State(initialValue: speech.day != nil)
        if let saved = speech.day { _day = State(initialValue: saved) }
    }

    private var canSave: Bool {
        !speech.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && speech.text.split(whereSeparator: \.isWhitespace).count >= 5
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("For example: Best man's toast", text: $speech.title)
                        .focused($typing)
                }
                .listRowBackground(Theme.card)
                Section {
                    TextEditor(text: $speech.text)
                        .focused($typing)
                        .frame(minHeight: 220)
                        .scrollContentBackground(.hidden)
                } header: {
                    Text("Your words")
                } footer: {
                    Text(textNote)
                }
                .listRowBackground(Theme.card)
                Section {
                    Toggle("Aim for a length", isOn: $hasTarget.animation())
                    if hasTarget {
                        Stepper("Target \(TargetTime.clock(targetSeconds))", value: $targetSeconds, in: 30...OwnSpeech.longestTarget, step: 15)
                    }
                } footer: {
                    Text("A pace guide shows while you speak, and each result says how close you came.")
                }
                .listRowBackground(Theme.card)
                Section {
                    Toggle("I have a date for it", isOn: $hasDay.animation())
                    if hasDay {
                        DatePicker("Speech day", selection: $day, in: Calendar.current.startOfDay(for: Date())..., displayedComponents: .date)
                    }
                } footer: {
                    Text("Each day until then, the app suggests one short practice, getting tougher as the day nears.")
                }
                .listRowBackground(Theme.card)
                if !isNew {
                    Section {
                        Button("Delete speech", role: .destructive) { confirmDelete = true }
                    } footer: {
                        Text("Its takes stay in the Gallery.")
                    }
                    .listRowBackground(Theme.card)
                }
            }
            .font(Theme.body(17))
            .foregroundStyle(Theme.ink)
            .tint(Theme.accent)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            // Typing fills the screen with the keyboard: a drag or Done puts it away.
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(isNew ? "New speech" : "Edit speech")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { typing = false }
                }
            }
            .confirmationDialog("Delete “\(speech.title)”?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete speech", role: .destructive) {
                    store.delete(speech)
                    dismiss()
                }
            } message: {
                Text("The text is removed from this iPhone. Its takes stay in the Gallery.")
            }
        }
    }

    private var textNote: String {
        let words = speech.wordCount
        guard words > 0 else { return "Paste or type the words you will say. They stay on this iPhone and are never sent anywhere." }
        let easy = speech.easySeconds
        var note = "\(words) words · about \(TargetTime.clock(easy)) at an easy pace."
        if easy > Recorder.speechLimit {
            note += " A take can run up to \(TargetTime.clock(Recorder.speechLimit)), so rehearse a longer speech in parts."
        }
        return note
    }

    private func save() {
        speech.title = speech.title.trimmingCharacters(in: .whitespacesAndNewlines)
        speech.text = speech.text.trimmingCharacters(in: .whitespacesAndNewlines)
        speech.target = hasTarget ? targetSeconds : nil
        // Noon, so travelling to another time zone doesn't move it to the day before or after.
        speech.day = hasDay ? Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day : nil
        store.save(speech)
        dismiss()
    }
}
