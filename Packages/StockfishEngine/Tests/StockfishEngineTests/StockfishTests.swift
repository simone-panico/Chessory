import StockfishEngine
import Testing

private let startPosition = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
private let backRankMate = "6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1"

@Suite(.timeLimit(.minutes(1)))
struct StockfishTests {
    @Test func findsMateInOne() async throws {
        let engine = Stockfish()
        let last = try #require(await collect(try engine.analyze(fen: backRankMate, depth: 8)).last)
        #expect(last.score == .mate(in: 1))
        #expect(last.principalVariation.first == "a1a8")
    }

    @Test func searchesStartPositionToRequestedDepth() async throws {
        let engine = Stockfish()
        let last = try #require(await collect(try engine.analyze(fen: startPosition, depth: 12)).last)
        #expect(last.depth == 12)
        guard case .centipawns(let centipawns) = last.score else {
            Issue.record("Expected a centipawn score, got \(last.score)")
            return
        }
        #expect(abs(centipawns) < 100)
    }

    @Test func rejectsInvalidPosition() {
        let engine = Stockfish()
        #expect(throws: InvalidPosition.self) {
            try engine.analyze(fen: "8/8/8/8/8/8/8/8 w - - 0 1", depth: 1)
        }
    }

    @Test func newAnalysisEndsThePreviousOne() async throws {
        let engine = Stockfish()
        let first = try engine.analyze(fen: startPosition, depth: 60)
        let second = try engine.analyze(fen: backRankMate, depth: 8)
        _ = await collect(first)
        let last = try #require(await collect(second).last)
        #expect(last.score == .mate(in: 1))
    }
}

private func collect(_ stream: AsyncStream<Evaluation>) async -> [Evaluation] {
    var evaluations: [Evaluation] = []
    for await evaluation in stream {
        evaluations.append(evaluation)
    }
    return evaluations
}
