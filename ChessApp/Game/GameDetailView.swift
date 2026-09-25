import SwiftUI

struct GameDetailView: View {
    let game: SavedGame

    var body: some View {
        MoveList(moves: game.moves, clocks: game.clocks, result: game.result)
            .navigationTitle(game.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ShareLink("Share PGN", item: game.pgn)
            }
    }
}
