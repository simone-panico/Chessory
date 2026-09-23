import ChessRules
import Testing

struct PerftCase: Sendable, CustomTestStringConvertible {
    let name: String
    let fen: String
    let counts: [Int]

    var testDescription: String { name }
}

@Suite(.timeLimit(.minutes(1)))
struct PerftTests {
    static let cases = [
        PerftCase(name: "initial", fen: GameState.initial.fen, counts: [20, 400, 8902, 197_281]),
        PerftCase(name: "kiwipete", fen: kiwipete, counts: [48, 2039, 97_862]),
        PerftCase(name: "position 3", fen: "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", counts: [14, 191, 2812, 43_238]),
        PerftCase(name: "position 4", fen: "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", counts: [6, 264, 9467, 422_333]),
        PerftCase(name: "position 4 mirrored", fen: "r2q1rk1/pP1p2pp/Q4n2/bbp1p3/Np6/1B3NBn/pPPP1PPP/R3K2R b KQ - 0 1", counts: [6, 264, 9467, 422_333]),
        PerftCase(name: "position 5", fen: "rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", counts: [44, 1486, 62_379]),
        PerftCase(name: "position 6", fen: "r4rk1/1pp1qppp/p1np1n2/2b1p1B1/2B1P1b1/P1NP1N2/1PP1QPPP/R4RK1 w - - 0 10", counts: [46, 2079, 89_890]),
    ]

    @Test(arguments: cases)
    func countsMatchReference(_ perftCase: PerftCase) {
        let state = GameState(fen: perftCase.fen)!
        for (index, nodes) in perftCase.counts.enumerated() {
            #expect(perft(state, depth: index + 1) == nodes, "depth \(index + 1)")
        }
    }
}
