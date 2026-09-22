import SwiftUI

@main
struct MyApp: App {
    @State private var boardSession = BoardSession()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(boardSession)
        }
    }
}
