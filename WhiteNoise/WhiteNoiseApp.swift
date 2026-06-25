import SwiftUI

@main
struct WhiteNoiseApp: App {
    init() {
        AudioManager.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
