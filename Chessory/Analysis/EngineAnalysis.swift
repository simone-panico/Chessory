import ChessnutProtocol
import ChessRules
import Observation

@Observable
final class EngineAnalysis {
    private var lines: [String: EngineLine] = [:]

    func line(at state: GameState) -> EngineLine? {
        lines[state.fen]
    }

    func analyze(_ state: GameState) async {
        let fen = state.fen
        guard (lines[fen]?.depth ?? 0) < EngineService.depth else { return }
        for await line in await EngineService.shared.lines(at: state) where line.depth >= (lines[fen]?.depth ?? 0) {
            lines[fen] = line
        }
    }
}

extension EngineAnalysis {
    func evaluations(in game: Game) -> [Double] {
        var last = 0.5
        return game.positions.map { state in
            if let points = line(at: state)?.score.expectedPoints ?? (state.legalMoves.isEmpty ? state.result.points(for: .white) : nil) {
                last = points
            }
            return last
        }
    }
}

extension Game {
    var positions: [GameState] {
        [start] + plies.map(\.state)
    }
}
