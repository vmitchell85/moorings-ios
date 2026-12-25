import SwiftUI

@main
struct TreeToppersApp: App {
    @State private var progress = ProgressStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(progress)
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @State private var path: [Int] = []

    var body: some View {
        NavigationStack(path: $path) {
            LevelSelectView()
                .navigationDestination(for: Int.self) { number in
                    GameView(level: Levels.all[number - 1], path: $path)
                        .id(number)
                }
        }
        .tint(Theme.gold)
        #if DEBUG
        .onAppear {
            // Screenshot hook: `-openLevel 3` launches straight into level 3.
            let number = UserDefaults.standard.integer(forKey: "openLevel")
            if Levels.all.indices.contains(number - 1) { path = [number] }
        }
        #endif
    }
}
