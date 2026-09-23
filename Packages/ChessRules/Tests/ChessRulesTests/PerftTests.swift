import ChessRules
import Testing

@Suite(.timeLimit(.minutes(1)))
struct PerftTests {
    @Test(arguments: [(1, 20), (2, 400), (3, 8902), (4, 197_281)])
    func initialPosition(_ expectation: (depth: Int, nodes: Int)) {
        #expect(perft(.initial, depth: expectation.depth) == expectation.nodes)
    }

    @Test(arguments: [(1, 48), (2, 2039), (3, 97_862)])
    func kiwipete(_ expectation: (depth: Int, nodes: Int)) {
        let state = GameState(fen: ChessRulesTests.kiwipete)!
        #expect(perft(state, depth: expectation.depth) == expectation.nodes)
    }

    @Test func position3() {
        let state = GameState(fen: "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1")!
        #expect(perft(state, depth: 4) == 43_238)
    }

    @Test func position5() {
        let state = GameState(fen: "rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8")!
        #expect(perft(state, depth: 3) == 62_379)
    }
}
