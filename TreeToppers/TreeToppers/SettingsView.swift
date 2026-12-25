import SwiftUI

struct SettingsView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @AppStorage("showCounts") private var showCounts = true
    @AppStorage("showMistakes") private var showMistakes = true
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Row & column counts", isOn: $showCounts)
                    Toggle("Highlight mistakes", isOn: $showMistakes)
                } footer: {
                    Text("Counts show how many squares in each row and column are covered by stars. Each level has one answer with the counts; without them, any placement that follows the rules wins.")
                }
                Section {
                    Button("Reset all progress", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
            .confirmationDialog("Erase solved levels and boards?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset progress", role: .destructive) { progress.resetAll() }
            }
        }
    }
}

struct RulesView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                rule(TreeGlyph(size: 28), "Every tree gets its own star piece, placed directly above, below, left, or right of it.")
                rule(StarGlyph(size: 28), "A single star covers one square.")
                rule(DoubleStarGlyph(size: 14), "A double star covers two side-by-side squares, across or down. Only one of them needs to touch its tree.")
                rule(Image(systemName: "square.grid.3x3.middle.filled"), "Star pieces never touch each other, not even at the corners.")
                rule(Image(systemName: "number"), "The numbers by each row and column count the squares covered by stars there. A double counts once for each square.")
                rule(Image(systemName: "hand.tap"), "Pick a piece from the tray, then tap the board. A double takes two taps on side-by-side squares. Tap a piece to remove it. Use dots to mark squares you know are empty.")
            }
            .navigationTitle("How to Play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private func rule(_ icon: some View, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            icon.frame(width: 32).foregroundStyle(Theme.gold)
            Text(text)
        }
        .padding(.vertical, 4)
    }
}
