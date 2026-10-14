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
