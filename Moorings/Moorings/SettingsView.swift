import SwiftUI

struct SettingsView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @AppStorage("showMistakes") private var showMistakes = true
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Highlight mistakes", isOn: $showMistakes)
                } footer: {
                    Text("Marks boats that touch another boat or have no buoy beside them.")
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
                rule(BuoyGlyph(size: 30), "Every buoy gets its own boat, moored directly above, below, left, or right of it.")
                rule(BoatGlyph(width: 16, length: 26), "A dinghy covers one square.")
                rule(BoatGlyph(width: 12, length: 30, horizontal: true, seats: 3), "A longboat covers two side-by-side squares, across or down. Only one of them needs to touch its buoy.")
                rule(Image(systemName: "square.grid.3x3.middle.filled"), "Boats never touch each other, not even at the corners.")
                rule(Image(systemName: "number"), "The numbers beside each row and column count the squares covered by boats there. A longboat counts once for each square.")
                rule(Image(systemName: "hand.tap"), "Pick a boat from the dock, then tap the water. A longboat takes two taps on side-by-side squares. Tap a boat to remove it. Use dots to mark squares you know are empty.")
            }
            .navigationTitle("How to Play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private func rule(_ icon: some View, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            icon.frame(width: 34).foregroundStyle(Theme.amber)
            Text(text)
        }
        .padding(.vertical, 4)
    }
}
