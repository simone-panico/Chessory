import ChessRules
import Observation
import StockfishEngine

@Observable
final class EngineAnalysis {
    private static let depth = 16

    private var latest: EngineLine?
    @ObservationIgnored private let engine = Engine(threads: 1)

    var score: Evaluation.Score? {
        latest?.score
    }

    func line(at state: GameState) -> EngineLine? {
        latest?.state == state ? latest : nil
    }

    func analyze(_ state: GameState) async {
        guard let lines = try? await engine.lines(at: state, depth: Self.depth) else { return }
        for await line in lines {
            latest = line
        }
    }
}
