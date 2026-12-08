import SwiftUI

@main
struct NumZPuZZApp: App {
    var body: some Scene {
        WindowGroup("NumZPuZZ") {
            ContentView()
        }
        .defaultSize(width: 480, height: 580)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}
