import ChessRules
import Observation
import StockfishEngine

@Observable
final class EngineAnalysis {
    private static let depth = 16
    private static let minimumDepth = 8

    private var lines: [String: EngineLine] = [:]
    @ObservationIgnored private let engine = Engine(threads: 1)

    func line(at state: GameState) -> EngineLine? {
        lines[state.fen]
    }

    func analyze(_ state: GameState) async {
        let fen = state.fen
        guard (lines[fen]?.depth ?? 0) < Self.depth else { return }
        guard let stream = try? await engine.lines(at: state, depth: Self.depth) else { return }
        for await line in stream where line.depth >= max(Self.minimumDepth, lines[fen]?.depth ?? 0) {
            lines[fen] = line
        }
    }
}
