import ChessRules
import ChessnutProtocol
import Testing

struct GameTests {
    @Test func recordsCastling() {
        var game = Game()
        game.observe("e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "g8f6", "e1g1")
        #expect(game.sanMoves == ["e4", "e5", "Nf3", "Nc6", "Bc4", "Nf6", "O-O"])
    }

    @Test func recordsEnPassant() {
        var game = Game()
        game.observe("e2e4", "a7a6", "e4e5", "d7d5", "e5d6")
        #expect(game.sanMoves.last == "exd6")
    }

    @Test func recordsPromotion() {
        var game = Game(start: GameState(fen: "4k3/P7/8/8/8/8/8/4K3 w - - 0 1")!)
        game.observe(Position(fen: "Q3k3/8/8/8/8/8/8/4K3")!)
        #expect(game.sanMoves == ["a8=Q+"])
    }

    @Test func ignoresTransientPosition() {
        var game = Game()
        game.observe("e2e4")
        game.observe(game.state.position.placing(nil, at: .e8))
        #expect(game.sanMoves == ["e4"])
    }

    @Test func ignoresUnchangedPosition() {
        var game = Game()
        game.observe("e2e4")
        game.observe(game.state.position)
        #expect(game.sanMoves == ["e4"])
    }

    @Test func takesBackOnPreviousPosition() {
        var game = Game()
        game.observe("e2e4", "e7e5")
        game.observe(GameState.initial.playing("e2e4").position)
        #expect(game.sanMoves == ["e4"])
    }

    @Test func resetsOnStartPosition() {
        var game = Game()
        game.observe("e2e4", "e7e5")
        game.observe(.standard)
        #expect(game.sanMoves.isEmpty)
    }

    @Test func reportsCheckmate() {
        var game = Game()
        game.observe("e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6", "h5f7")
        #expect(game.result == .whiteWins)
    }
}
