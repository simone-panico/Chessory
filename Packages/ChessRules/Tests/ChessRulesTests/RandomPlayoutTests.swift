import ChessRules
import Testing

@Suite(.timeLimit(.minutes(1)))
struct RandomPlayoutTests {
    @Test(arguments: 0..<20)
    func sanIsUniqueAndRoundTrips(seed: Int) {
        var generator = SeededGenerator(seed: UInt64(seed))
        var state = GameState.initial
        for _ in 0..<80 {
            let moves = state.legalMoves
            guard let chosen = moves.randomElement(using: &generator) else { break }

            let sans = moves.map { state.san(for: $0) }
            let bodies = sans.map { $0.filter { !"+#".contains($0) } }
            #expect(Set(bodies).count == bodies.count, "\(state.fen) \(sans)")

            let san = sans[moves.firstIndex(of: chosen)!]
            #expect(state.move(san: san) == chosen, "\(state.fen) \(san)")
            #expect(GameState(fen: state.fen) == state)

            state = state.applying(chosen)
        }
    }
}
