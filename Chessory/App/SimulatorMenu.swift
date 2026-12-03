#if targetEnvironment(simulator)
import ChessRules
import ChessnutProtocol
import SwiftUI

struct SimulatorMenu: View {
    @Environment(GameRecorder.self) private var recorder

    var body: some View {
        Menu("Simulate", systemImage: "wand.and.stars") {
            Button("Play random move", systemImage: "die.face.5") {
                let state = recorder.game.state
                guard let move = state.legalMoves.randomElement() else { return }
                recorder.observe(state.applying(move).position)
            }
            .disabled(recorder.isOver)
            Button("Slide random move", systemImage: "hand.draw") {
                slideRandomMove()
            }
            .disabled(recorder.isOver)
            Button("Correct last move", systemImage: "arrow.triangle.2.circlepath") {
                correctLastMove()
            }
            .disabled(recorder.game.plies.isEmpty || recorder.isOver)
            Button("Play sample game", systemImage: "text.book.closed") {
                for ply in Game(san: SampleGames.opera).plies {
                    recorder.observe(ply.state.position)
                }
            }
            .disabled(!recorder.game.plies.isEmpty || recorder.isOver)
            Button("Take back", systemImage: "arrow.uturn.backward") {
                let previous = recorder.game.plies.dropLast().last?.state ?? recorder.game.start
                recorder.observe(previous.position)
            }
            .disabled(recorder.game.plies.isEmpty || recorder.isOver)
            Button("Reset pieces", systemImage: "arrow.counterclockwise") {
                recorder.observe(recorder.game.start.position)
            }
            .disabled(recorder.boardPosition == recorder.game.start.position)
        }
        .task {
            if recorder.boardPosition == nil {
                recorder.observe(recorder.game.start.position)
            }
        }
    }

    private func slideRandomMove() {
        let state = recorder.game.state
        let slides = state.legalMoves.map { move in (move, path(of: move, in: state.legalMoves)) }
            .filter { !$0.1.isEmpty }
        guard let (move, path) = slides.randomElement() else { return }
        Task {
            for step in path + [move] {
                recorder.observe(state.applying(step).position)
                try? await Task.sleep(for: .milliseconds(120))
            }
        }
    }

    private func correctLastMove() {
        let game = recorder.game
        let previous = game.plies.dropLast().last?.state ?? game.start
        guard let last = game.plies.last,
            let move = previous.legalMoves.filter({ $0 != last.move }).randomElement()
        else { return }
        recorder.observe(previous.applying(move).position)
    }

    private func path(of move: Move, in moves: [Move]) -> [Move] {
        let files = move.to.file.rawValue - move.from.file.rawValue
        let ranks = move.to.rank.rawValue - move.from.rank.rawValue
        let steps = max(abs(files), abs(ranks))
        guard steps > 1, files == 0 || ranks == 0 || abs(files) == abs(ranks) else { return [] }
        let path = (1..<steps).compactMap { step in
            moves.first {
                $0.from == move.from && $0.promotion == nil
                    && $0.to.file.rawValue == move.from.file.rawValue + files / steps * step
                    && $0.to.rank.rawValue == move.from.rank.rawValue + ranks / steps * step
            }
        }
        return path.count == steps - 1 ? path : []
    }
}
#endif
