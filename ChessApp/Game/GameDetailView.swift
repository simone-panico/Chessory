import ChessRules
import SwiftUI

struct GameDetailView: View {
    let game: SavedGame
    @State private var replay: Game?
    @State private var analysis: EngineAnalysis?
    @State private var ply = 0
    @State private var exploration: Game?
    @State private var isFlipped = false
    @State private var pane = GamePane.board

    private var branch: Int? {
        guard let replay, let exploration else { return nil }
        return zip(exploration.plies, replay.plies).prefix { $0.move == $1.move }.count
    }

    private var selectedPly: Binding<Int> {
        Binding {
            min(ply, branch ?? ply)
        } set: {
            ply = $0
            exploration = nil
            pane = .board
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let replay {
                GamePanePicker(selection: $pane)
                switch pane {
                case .board:
                    board(replay)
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
            if game.result != .ongoing {
                analysis = EngineAnalysis()
            }
        }
    }

    private func board(_ replay: Game) -> some View {
        let line = exploration ?? replay
        let current = ply == 0 ? nil : line.plies[ply - 1]
        let state = current?.state ?? line.start
        let engineLine = analysis?.line(at: state)
        return VStack(spacing: 0) {
            if let analysis {
                EngineLineView(line: engineLine, state: state)
                EvalBar(score: analysis.score, state: state)
            }
            BoardView(state: state, lastMove: current?.move, arrow: engineLine?.bestMove, isFlipped: isFlipped) { move in
                play(move, replay: replay)
            }
            controls(last: line.plies.count)
            Button("Back to game", systemImage: "arrow.uturn.backward") {
                ply = min(ply, branch ?? ply)
                exploration = nil
            }
            .buttonStyle(.glassProminent)
            .opacity(exploration == nil ? 0 : 1)
            .disabled(exploration == nil)
        }
        .frame(maxHeight: .infinity)
        .task(id: state) {
            await analysis?.analyze(state)
        }
    }

    private func play(_ move: Move, replay: Game) {
        var line = exploration ?? replay
        while line.plies.count > ply {
            line.takeBack()
        }
        line.play(move)
        ply += 1
        exploration = replay.plies.starts(with: line.plies) ? nil : line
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
