import ChessRules
import StockfishEngine

actor Engine {
    private let threads: Int
    private lazy var stockfish = Stockfish(threads: threads)

    init(threads: Int) {
        self.threads = threads
    }

    func lines(at state: GameState, depth: Int) throws(InvalidPosition) -> AsyncStream<EngineLine> {
        let evaluations = try stockfish.analyze(fen: state.fen, depth: depth)
        return AsyncStream { continuation in
            let task = Task.detached {
                for await evaluation in evaluations {
                    if let line = EngineLine(evaluation, at: state) {
                        continuation.yield(line)
                    }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
