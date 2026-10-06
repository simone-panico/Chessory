import ChessRules
import Observation
import StockfishEngine

@Observable
final class EngineAnalysis {
    private static let depth = 20

    private var latest: EngineLine?
    @ObservationIgnored private let engine = Engine()

    var score: Evaluation.Score? {
        latest?.score
    }

    func line(at state: GameState) -> EngineLine? {
        latest?.state == state ? latest : nil
    }

    func analyze(_ state: GameState) async {
        guard let evaluations = try? await engine.analyze(fen: state.fen, depth: Self.depth) else { return }
        for await evaluation in evaluations {
            if let line = EngineLine(evaluation, at: state) {
                latest = line
            }
        }
    }
}

private actor Engine {
    private lazy var stockfish = Stockfish(threads: 2)

    func analyze(fen: String, depth: Int) throws(InvalidPosition) -> AsyncStream<Evaluation> {
        try stockfish.analyze(fen: fen, depth: depth)
    }
}
