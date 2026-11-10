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

    @Test func replacesLastMoveWhenPieceMovesOn() {
        var game = Game()
        game.observe("e2e4", "e7e5", "g1f3")
        game.observe(GameState.initial.playing("e2e4", "e7e5", "g1h3").position)
        #expect(game.sanMoves == ["e4", "e5", "Nh3"])
    }

    @Test func replacesLastMoveWithAnotherPiece() {
        var game = Game()
        game.observe("e2e4", "e7e5", "g1f3")
        game.observe(GameState.initial.playing("e2e4", "e7e5", "f1c4").position)
        #expect(game.sanMoves == ["e4", "e5", "Bc4"])
    }

    @Test func takesBackSeveralMovesAtOnce() {
        var game = Game()
        game.observe("e2e4", "e7e5", "g1f3", "g8f6")
        game.observe(GameState.initial.playing("e2e4").position)
        #expect(game.sanMoves == ["e4"])
    }

    @Test func limitsTakebackToLastMove() {
        var game = Game()
        game.observe("e2e4", "e7e5")
        game.observe(.standard, maxTakeback: 1)
        #expect(game.sanMoves == ["e4", "e5"])
        game.observe(GameState.initial.playing("e2e4", "d7d5").position, maxTakeback: 1)
        #expect(game.sanMoves == ["e4", "d5"])
        game.observe(GameState.initial.playing("e2e4").position, maxTakeback: 1)
        #expect(game.sanMoves == ["e4"])
    }

    @Test func resetsOnStartPosition() {
        var game = Game()
        game.observe("e2e4", "e7e5")
        game.observe(.standard)
        #expect(game.sanMoves.isEmpty)
    }

    @Test func recordsRepetitionAsMoves() {
        var game = Game()
        game.observe("g1f3", "g8f6", "f3g1", "f6g8")
        #expect(game.sanMoves == ["Nf3", "Nf6", "Ng1", "Ng8"])
    }

    @Test func takesBackToMostRecentOccurrence() {
        var game = Game()
        game.observe("g1f3", "g8f6", "f3g1", "f6g8", "e2e4", "e7e5")
        game.observe(.standard)
        #expect(game.sanMoves == ["Nf3", "Nf6", "Ng1", "Ng8"])
    }

    @Test func reportsCheckmate() {
        var game = Game()
        game.observe("e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6", "h5f7")
        #expect(game.result == .whiteWins)
    }

    @Test func reportsPlayedMove() {
        var game = Game()
        #expect(game.observe(GameState.initial.playing("e2e4").position) == Move(uci: "e2e4"))
        #expect(game.observe(.standard) == nil)
    }

    @Test func replaysSanMoves() {
        var game = Game()
        game.play("e2e4", "d7d5", "e4e5", "f7f5", "e5f6", "g8f6", "g1f3", "e7e6", "f1c4", "f8d6", "e1g1", "e8g8")
        #expect(Game(san: game.sanMoves) == game)
    }

    @Test func replaysPromotionFromCustomStart() {
        let start = GameState(fen: "4k3/P7/8/8/8/8/8/4K3 w - - 0 1")!
        var game = Game(start: start)
        game.play("a7a8q")
        #expect(Game(start: start, san: game.sanMoves) == game)
    }

    @Test func stopsReplayAtUnknownSan() {
        #expect(Game(san: ["e4", "Qh9", "e5"]).sanMoves == ["e4"])
    }
}
