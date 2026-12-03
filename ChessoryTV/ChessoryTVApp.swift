import SwiftData
import SwiftUI

@main
struct ChessoryTVApp: App {
    @State private var sharing = FriendSharing()
    @AppStorage(SettingsKey.boardTheme) private var boardTheme = BoardTheme.brown

    var body: some Scene {
        WindowGroup {
            TVHomeView()
                .environment(sharing)
                .environment(\.boardTheme, boardTheme)
                .task {
                    sharing.signIn()
                }
        }
        .modelContainer(for: SavedGame.self)
    }
}
