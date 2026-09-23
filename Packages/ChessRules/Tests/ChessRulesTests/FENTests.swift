import ChessRules
import Testing

struct FENTests {
    @Test func initialPosition() {
        #expect(GameState.initial.fen == "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1")
    }

    @Test func roundTrip() {
        #expect(GameState(fen: kiwipete)?.fen == kiwipete)
    }

    @Test func afterDoublePush() {
        #expect(GameState.initial.playing("e2e4").fen == "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1")
    }

    @Test func rejectsMissingFields() {
        #expect(GameState(fen: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w") == nil)
    }

    @Test func rejectsMissingKing() {
        #expect(GameState(fen: "8/8/8/8/8/8/8/4K3 w - - 0 1") == nil)
    }

    @Test func rejectsShortRank() {
        #expect(GameState(fen: "rnbqkbnr/ppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1") == nil)
    }
}
