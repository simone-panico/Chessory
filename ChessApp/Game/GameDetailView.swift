import ChessRules
import SwiftUI

struct GameDetailView: View {
    let game: SavedGame
    @State private var replay: Game?
    @State private var ply = 0
    @State private var isFlipped = false
    @State private var pane = GamePane.board

    private var selectedPly: Binding<Int> {
        Binding {
            ply
        } set: {
            ply = $0
            pane = .board
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let replay {
                GamePanePicker(selection: $pane)
                switch pane {
                case .board:
                    VStack(spacing: 0) {
                        BoardView(
                            state: ply == 0 ? replay.start : replay.plies[ply - 1].state,
                            lastMove: ply == 0 ? nil : replay.plies[ply - 1].move,
                            isFlipped: isFlipped
                        )
                        controls(last: replay.plies.count)
                    }
                    .frame(maxHeight: .infinity)
                case .moves:
                    MoveList(moves: replay.sanMoves, clocks: game.clocks, result: game.result, selection: selectedPly)
                }
            }
        }
        .navigationTitle(game.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Flip board", systemImage: "arrow.up.arrow.down") {
                isFlipped.toggle()
            }
            ShareLink("Share PGN", item: game.pgn)
        }
        .task {
            let replay = Game(san: game.moves)
            ply = replay.plies.count
            self.replay = replay
        }
    }

    private func controls(last: Int) -> some View {
        HStack(spacing: 12) {
            step("First move", systemImage: "backward.end.fill", to: 0, last: last)
            step("Previous move", systemImage: "chevron.backward", to: ply - 1, last: last)
            step("Next move", systemImage: "chevron.forward", to: ply + 1, last: last)
            step("Last move", systemImage: "forward.end.fill", to: last, last: last)
        }
        .buttonStyle(.glass)
        .controlSize(.large)
        .padding()
    }

    private func step(_ title: String, systemImage: String, to target: Int, last: Int) -> some View {
        Button {
            ply = target
        } label: {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .frame(maxWidth: .infinity)
        }
        .disabled(!(0...last).contains(target) || target == ply)
    }
}
