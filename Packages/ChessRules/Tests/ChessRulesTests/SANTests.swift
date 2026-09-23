import ChessRules
import ChessnutProtocol
import Testing

struct SANTests {
    @Test func plainMoves() {
        #expect(GameState.initial.san(for: Move(uci: "e2e4")!) == "e4")
        #expect(GameState.initial.san(for: Move(uci: "g1f3")!) == "Nf3")
    }

    @Test func disambiguatesByFile() {
        let state = GameState(fen: "4k3/8/8/8/8/5N2/8/1N2K3 w - - 0 1")!
        #expect(state.san(for: Move(uci: "b1d2")!) == "Nbd2")
    }

    @Test func disambiguatesByRank() {
        let state = GameState(fen: "4k3/8/8/R7/8/8/8/R3K3 w - - 0 1")!
        #expect(state.san(for: Move(uci: "a1a3")!) == "R1a3")
    }

    @Test func disambiguatesByFullSquare() {
        let state = GameState(fen: "1k6/8/8/8/Q6Q/8/8/4K2Q w - - 0 1")!
        #expect(state.san(for: Move(uci: "h4e4")!) == "Qh4e4")
    }

    @Test func ignoresPinnedRival() {
        let state = GameState(fen: "4k3/8/8/7b/8/5N2/8/1N1K4 w - - 0 1")!
        #expect(state.san(for: Move(uci: "b1d2")!) == "Nd2")
    }

    @Test func pawnCaptureWithPromotionAndCheck() {
        let state = GameState(fen: "3r1k2/4P3/8/8/8/8/8/4K3 w - - 0 1")!
        #expect(state.san(for: Move(uci: "e7d8q")!) == "exd8=Q+")
    }

    @Test func enPassant() {
        let state = GameState.initial.playing("e2e4", "a7a6", "e4e5", "d7d5")
        #expect(state.san(for: Move(uci: "e5d6")!) == "exd6")
    }

    @Test func checkmate() {
        let state = GameState.initial.playing("e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6")
        #expect(state.san(for: Move(uci: "h5f7")!) == "Qxf7#")
    }

    @Test func castling() {
        let state = GameState(fen: "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")!
        #expect(state.san(for: Move(uci: "e1g1")!) == "O-O")
        #expect(state.san(for: Move(uci: "e1c1")!) == "O-O-O")
    }

    @Test func parsesSAN() {
        #expect(GameState.initial.move(san: "Nf3") == Move(uci: "g1f3"))
        #expect(GameState.initial.move(san: "Nf3!?") == Move(uci: "g1f3"))
        #expect(GameState.initial.move(san: "e4") == Move(uci: "e2e4"))
        #expect(GameState.initial.move(san: "Nf6") == nil)
    }

    @Test func parsesCastlingWithZeros() {
        let state = GameState(fen: "r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")!
        #expect(state.move(san: "0-0") == Move(uci: "e1g1"))
        #expect(state.move(san: "0-0-0") == Move(uci: "e1c1"))
    }
}
