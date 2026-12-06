import SwiftUI

@main
struct DroidMirrorApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 920, minHeight: 660)
        }
        .windowStyle(.titleBar)
    }
}
