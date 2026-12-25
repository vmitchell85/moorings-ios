import SwiftUI

struct LevelSelectView: View {
    @Environment(ProgressStore.self) private var progress
    @State private var showSettings = false
    @State private var showRules = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: 3)

    var body: some View {
        ZStack {
            WaterBackground()
            ScrollView {
                VStack(spacing: 22) {
                    header
                    progressCard
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(Levels.all) { level in
                            tile(level)
                        }
                    }
                }
                .padding(20)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { showRules = true } label: { Image(systemName: "questionmark.circle") }
                    .accessibilityLabel("How to play")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
                    .accessibilityLabel("Settings")
            }
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sheet(isPresented: $showRules) { RulesView() }
    }

    private var header: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                BuoyGlyph(size: 48)
                BoatGlyph(width: 26, length: 40)
                BoatGlyph(width: 26, length: 72, horizontal: true, seats: 3)
            }
            Text("Moorings")
                .font(.system(size: 42, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.foam)
            Text("Tie every boat to its buoy")
                .font(.subheadline)
                .foregroundStyle(Theme.water.opacity(0.75))
        }
    }

    private var progressCard: some View {
        let solved = progress.solved.count
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Progress").font(.headline)
                Spacer()
                Text("\(solved) of \(Levels.all.count) solved")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.amber)
            }
            ProgressView(value: Double(solved), total: Double(Levels.all.count))
                .tint(Theme.amber)
        }
        .foregroundStyle(Theme.foam)
        .padding(16)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.12)))
    }

    @ViewBuilder
    private func tile(_ level: Level) -> some View {
        let unlocked = progress.isUnlocked(level)
        let solved = progress.solved.contains(level.number)
        NavigationLink(value: level.number) {
            VStack(spacing: 6) {
                Text("\(level.number)")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Group {
                    if solved {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.amber)
                    } else if unlocked {
                        Text("\(level.buoys.count) buoys").font(.caption2.weight(.semibold))
                    } else {
                        Image(systemName: "lock.fill")
                    }
                }
                .font(.caption)
                .frame(height: 16)
            }
            .foregroundStyle(unlocked ? Theme.foam : Theme.foam.opacity(0.4))
            .frame(maxWidth: .infinity)
            .frame(height: 92)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(solved ? Theme.deep : unlocked ? Theme.teal : Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(solved ? Theme.amber : .white.opacity(0.15), lineWidth: solved ? 2 : 1)
            )
        }
        .disabled(!unlocked)
        .accessibilityLabel("Level \(level.number)\(solved ? ", solved" : unlocked ? "" : ", locked")")
    }
}
