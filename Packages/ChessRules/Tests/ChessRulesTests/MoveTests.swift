import ChessRules
import ChessnutProtocol
import Testing

struct MoveTests {
    @Test func parsesPlainMove() {
        #expect(Move(uci: "e2e4") == Move(from: .e2, to: .e4))
    }

    @Test func parsesPromotion() {
        #expect(Move(uci: "e7e8q") == Move(from: .e7, to: .e8, promotion: .queen))
    }

    @Test func rejectsMalformed() {
        #expect(Move(uci: "e2") == nil)
        #expect(Move(uci: "e7e8x") == nil)
        #expect(Move(uci: "z2e4") == nil)
    }

    @Test func roundTrips() {
        #expect(Move(from: .b7, to: .a8, promotion: .knight).uci == "b7a8n")
    }
}
