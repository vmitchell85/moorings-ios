import SwiftUI

struct LevelSelectView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.skin) private var skin
    /// The level open beside the list, in the sidebar layout.
    let current: Int?
    let open: (Int) -> Void
    @State private var showSettings = false
    @State private var showRules = false
    /// Chapters the player opened or closed by hand. Finished chapters start closed.
    @State private var toggled: Set<Int> = []

    private let columns = [GridItem(.adaptive(minimum: 54, maximum: 84), spacing: 10)]

    /// The first level the player has not solved yet, if any.
    private var nextLevel: Level? {
        Levels.all.first { progress.isUnlocked($0) && !progress.solved.contains($0.number) }
    }

    var body: some View {
        ZStack {
            ThemeBackground()
            ScrollView {
                LazyVStack(spacing: 18, pinnedViews: [.sectionHeaders]) {
                    header
                    continueCard
                    ForEach(Levels.chapters(named: skin.text.chapters)) { chapter in
                        chapterSection(chapter)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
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
        #if DEBUG
        // Screenshot hooks: `-openSettings YES` or `-openRules YES` opens that sheet at launch.
        .onAppear {
            showSettings = UserDefaults.standard.bool(forKey: "openSettings")
            showRules = UserDefaults.standard.bool(forKey: "openRules")
        }
        #endif
    }

    private var header: some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                Piece.fixed(44)
                Piece.single(42)
                Piece.double(length: 70, thickness: 36, variant: 1)
            }
            Text(skin.text.title)
                .font(.system(size: 38, weight: .heavy, design: .rounded))
                .foregroundStyle(skin.palette.text)
            Text(skin.text.tagline)
                .font(.subheadline)
                .foregroundStyle(skin.palette.mutedText.opacity(0.8))
        }
    }

    private var continueCard: some View {
        let solved = progress.solved.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Progress").font(.headline)
                Spacer()
                Text("\(solved) of \(Levels.all.count) solved")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(skin.palette.emphasis)
            }
            ProgressView(value: Double(solved), total: Double(Levels.all.count))
                .tint(skin.palette.accent)
            if let next = nextLevel {
                Button { open(next.number) } label: {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Continue").fontWeight(.bold)
                        Spacer()
                        Text("Level \(next.number)").monospacedDigit()
                        Image(systemName: "chevron.right").font(.caption.weight(.bold))
                    }
                    .foregroundStyle(skin.palette.onAccent)
                    .padding(.horizontal, 16)
                    .frame(height: 48)
                    .background(skin.palette.accent, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Continue with level \(next.number)")
            }
        }
        .foregroundStyle(skin.palette.text)
        .padding(16)
        .background(skin.palette.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(skin.palette.text.opacity(0.12)))
    }

    private func chapterSection(_ chapter: Chapter) -> some View {
        let unlocked = progress.isUnlocked(chapter.levels[0])
        let finished = chapter.levels.allSatisfy { progress.solved.contains($0.number) }
        let expanded = unlocked && finished == toggled.contains(chapter.index)
        return Section {
            if expanded {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(chapter.levels) { level in
                        tile(level)
                    }
                }
            }
        } header: {
            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    if toggled.remove(chapter.index) == nil { toggled.insert(chapter.index) }
                }
            } label: {
                chapterHeader(chapter, unlocked: unlocked, expanded: expanded)
            }
            .buttonStyle(.plain)
            .disabled(!unlocked)
            .accessibilityAddTraits(.isHeader)
        }
    }

    private func chapterHeader(_ chapter: Chapter, unlocked: Bool, expanded: Bool) -> some View {
        let solved = chapter.levels.filter { progress.solved.contains($0.number) }.count
        let first = chapter.levels[0].number, last = chapter.levels[chapter.levels.count - 1].number
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(chapter.name).font(.headline)
                Text(unlocked ? "Levels \(first)–\(last)" : "Solve level \(first - 1) to unlock")
                    .font(.caption)
                    .foregroundStyle(skin.palette.mutedText.opacity(0.8))
            }
            Spacer()
            if unlocked {
                Text("\(solved)/\(chapter.levels.count)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(solved == chapter.levels.count ? skin.palette.emphasis : skin.palette.text)
                ProgressView(value: Double(solved), total: Double(chapter.levels.count))
                    .tint(skin.palette.accent)
                    .frame(width: 56)
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.bold))
                    .rotationEffect(.degrees(expanded ? 0 : -90))
                    .foregroundStyle(skin.palette.mutedText.opacity(0.8))
            } else {
                Image(systemName: "lock.fill").foregroundStyle(skin.palette.text.opacity(0.5))
            }
        }
        .foregroundStyle(skin.palette.text.opacity(unlocked ? 1 : 0.55))
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14).fill(skin.palette.card.opacity(0.94)))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(skin.palette.text.opacity(0.1)))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func tile(_ level: Level) -> some View {
        let unlocked = progress.isUnlocked(level)
        let solved = progress.solved.contains(level.number)
        let isNext = unlocked && !solved
        let isOpen = level.number == current
        Button { open(level.number) } label: {
            Text("\(level.number)")
                .font(.system(size: 18, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(isNext ? skin.palette.onAccent : solved ? skin.palette.text
                                 : unlocked ? skin.palette.onButton : skin.palette.text.opacity(0.35))
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isNext ? skin.palette.accent : solved ? skin.palette.card
                              : unlocked ? skin.palette.button : skin.palette.text.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(isOpen ? skin.palette.text : solved ? skin.palette.accent.opacity(0.8)
                                      : skin.palette.text.opacity(0.12),
                                      lineWidth: isOpen ? 3 : solved ? 1.5 : 1)
                )
                .overlay(alignment: .topTrailing) {
                    if solved {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(skin.palette.accent)
                            .padding(4)
                    }
                }
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .accessibilityAddTraits(isOpen ? .isSelected : [])
        .accessibilityLabel("Level \(level.number)\(solved ? ", solved" : unlocked ? "" : ", locked")")
    }
}
