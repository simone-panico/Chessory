import SwiftUI

struct GamesView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "No games yet",
                systemImage: "clock.arrow.circlepath",
                description: Text("Finished games will appear here.")
            )
            .navigationTitle("Games")
        }
    }
}

#Preview {
    GamesView()
}
