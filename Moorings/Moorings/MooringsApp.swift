import SwiftUI

@main
struct MooringsApp: App {
    @State private var progress = ProgressStore()
    @AppStorage(Themes.storageKey) private var themeID = Themes.defaultID

    var body: some Scene {
        WindowGroup {
            let skin = Themes.named(themeID)
            ContentView()
                .environment(progress)
                .environment(\.skin, skin)
                .preferredColorScheme(skin.palette.scheme)
                .tint(skin.palette.accent)
        }
    }
}

/// Phones and narrow windows push the board over the level list. Wide windows (iPad,
/// an unfolded phone, a large Stage Manager window) show the list as a sidebar
/// beside the board. Both share `path`, so resizing across the boundary keeps the
/// open level.
struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var path: [Int] = []
    @State private var columns: NavigationSplitViewVisibility = .all
    @State private var session = GameSession()
    @State private var wide = false

    /// Below this window width the sidebar would squeeze the board, so it slides
    /// over the board instead of sitting beside it.
    private static let sideBySideWidth: CGFloat = 900

    var body: some View {
        GeometryReader { geo in
            Group {
                if sizeClass == .regular {
                    split
                } else {
                    stack
                }
            }
            .onChange(of: geo.size.width >= Self.sideBySideWidth, initial: true) { _, isWide in
                wide = isWide
                updateColumns()
            }
            .onChange(of: path.isEmpty) { updateColumns() }
        }
        .environment(session)
        #if DEBUG
        .onAppear {
            // Screenshot hook: `-openLevel 3` launches straight into level 3.
            let number = UserDefaults.standard.integer(forKey: "openLevel")
            if Levels.all.indices.contains(number - 1) { path = [number] }
        }
        #endif
    }

    private var stack: some View {
        NavigationStack(path: $path) {
            LevelSelectView(current: nil) { path = [$0] }
                .navigationDestination(for: Int.self) { game($0, onLevels: { path = [] }) }
        }
    }

    /// Wide windows keep the list beside the board. Narrower ones show the board alone,
    /// with the sidebar button sliding the list over it, unless no level is open yet.
    private func updateColumns() {
        columns = wide || path.isEmpty ? .all : .detailOnly
    }

    private var split: some View {
        NavigationSplitView(columnVisibility: $columns) {
            LevelSelectView(current: path.last) { number in
                path = [number]
                updateColumns()
            }
            .navigationSplitViewColumnWidth(min: 320, ideal: 360, max: 400)
        } detail: {
            NavigationStack {
                if let number = path.last {
                    game(number, onLevels: { columns = .all })
                } else {
                    ZStack {
                        ThemeBackground()
                        ContentUnavailableView("Pick a level", systemImage: "sailboat",
                                               description: Text("Choose a level from the list to start mooring."))
                    }
                }
            }
        }
        // A split view created mid-launch, mid-resize, or on unfolding ignores visibility
        // changes made while it is being built, so apply the right one once it is on screen.
        .task(id: wide) {
            await Task.yield()
            updateColumns()
        }
    }

    private func game(_ number: Int, onLevels: @escaping () -> Void) -> some View {
        GameView(level: Levels.all[number - 1],
                 onNext: number < Levels.all.count ? { path = [number + 1] } : nil,
                 onLevels: onLevels)
            .id(number)
    }
}
