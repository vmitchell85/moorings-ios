import SwiftUI

struct SettingsView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.skin) private var skin
    @Environment(\.dismiss) private var dismiss
    @AppStorage("showMistakes") private var showMistakes = true
    @AppStorage(Themes.storageKey) private var themeID = Themes.defaultID
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(Themes.all) { theme in
                        Button {
                            withAnimation(.easeInOut(duration: 0.3)) { themeID = theme.id }
                        } label: {
                            ThemeCard(theme: theme, selected: theme.id == skin.id)
                        }
                        .buttonStyle(.plain)
                        .listRowInsets(EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))
                        .listRowBackground(Color.clear)
                        .accessibilityLabel("\(theme.text.name) theme")
                        .accessibilityAddTraits(theme.id == skin.id ? .isSelected : [])
                    }
                } header: {
                    Text("Theme")
                } footer: {
                    Text("Every theme plays the same levels and shares your progress.")
                }
                Section {
                    Toggle("Highlight mistakes", isOn: $showMistakes)
                } footer: {
                    Text(skin.text.mistakesNote)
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

/// A theme's name and a small live board drawn in it.
private struct ThemeCard: View {
    let theme: Skin
    let selected: Bool

    var body: some View {
        let palette = theme.palette
        HStack(spacing: 14) {
            MiniBoard()
            VStack(alignment: .leading, spacing: 3) {
                Text(theme.text.name)
                    .font(.headline)
                    .foregroundStyle(palette.text)
                Text(theme.text.tagline)
                    .font(.caption)
                    .foregroundStyle(palette.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
                Text(theme.text.winTitle)
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(palette.emphasis)
            }
            Spacer(minLength: 0)
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(selected ? palette.accent : palette.text.opacity(0.4))
        }
        .padding(12)
        .background(ThemeBackground(fullScreen: false))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .strokeBorder(selected ? palette.accent : palette.text.opacity(0.15), lineWidth: selected ? 3 : 1))
        .environment(\.skin, theme)
        .contentShape(RoundedRectangle(cornerRadius: 16))
    }
}

/// Two rows of a solved board: a single beside its fixed piece and a double beside another.
private struct MiniBoard: View {
    @Environment(\.skin) private var skin
    private let cell: CGFloat = 30
    private let gap: CGFloat = 3
    private let inset: CGFloat = 4
    private let fixed: Set<Cell> = [Cell(row: 0, col: 1), Cell(row: 0, col: 3)]

    var body: some View {
        let palette = skin.palette, art = skin.art
        VStack(spacing: gap) {
            ForEach(0..<2, id: \.self) { r in
                HStack(spacing: gap) {
                    ForEach(0..<4, id: \.self) { c in
                        let isFixed = fixed.contains(Cell(row: r, col: c))
                        let shape = RoundedRectangle(cornerRadius: cell * 0.18)
                        ZStack {
                            shape.fill(isFixed ? palette.fixedCell : art.cellColor(row: r, col: c, palette: palette))
                            Canvas { gc, size in art.drawCell(&gc, Pen(size), row: r, col: c) }.clipShape(shape)
                            if isFixed { Piece.fixed(cell) }
                            if r == 0 && c == 0 { Piece.single(cell) }
                        }
                        .frame(width: cell, height: cell)
                    }
                }
            }
        }
        .padding(inset)
        .overlay(alignment: .topLeading) {
            Piece.double(length: 2 * cell + gap, thickness: cell, variant: 1)
                .offset(x: inset + 2 * (cell + gap), y: inset + cell + gap)
        }
        .background(RoundedRectangle(cornerRadius: 8).fill(palette.board))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.frame, lineWidth: 1.5))
        .accessibilityHidden(true)
    }
}

struct RulesView: View {
    @Environment(\.skin) private var skin
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let rules = skin.text.rules
        NavigationStack {
            List {
                rule(Piece.fixed(32), rules.fixed)
                rule(Piece.single(30), rules.single)
                rule(Piece.double(length: 34, thickness: 17), rules.double)
                rule(Image(systemName: "square.grid.3x3.middle.filled"), rules.spacing)
                rule(Image(systemName: "number"), rules.counts)
                rule(Image(systemName: "hand.tap"), rules.controls)
            }
            .navigationTitle("How to Play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }

    private func rule(_ icon: some View, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            icon.frame(width: 34).foregroundStyle(skin.palette.accent)
            Text(text)
        }
        .padding(.vertical, 4)
    }
}
