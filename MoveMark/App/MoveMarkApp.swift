import SwiftUI

@main
struct MoveMarkApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if DemoScene.isRequested { DemoScene() } else { HomeView() }
            #else
            HomeView()
            #endif
        }
    }
}
