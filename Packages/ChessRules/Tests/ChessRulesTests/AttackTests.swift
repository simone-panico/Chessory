import ChessRules
import ChessnutProtocol
import Testing

struct AttackTests {
    @Test func pawnsAttackDiagonallyForward() {
        let position = Position(fen: "4k3/8/8/3p4/2P1P3/8/8/4K3")!
        #expect(position.attackers(of: .d5, by: .white) == [.c4, .e4])
        #expect(position.attackers(of: .d5, by: .black) == [])
    }

    @Test func knightsKingsAndSlidersAttack() {
        let position = Position(fen: "4k3/8/8/3p4/4K3/4N3/8/3R4")!
        #expect(Set(position.attackers(of: .d5, by: .white)) == [.e3, .e4, .d1])
    }

    @Test func blockedSliderDoesNotAttack() {
        let position = Position(fen: "4k3/8/8/3p4/8/3P4/8/3R4")!
        #expect(position.attackers(of: .d5, by: .white) == [])
    }

    @Test func xRayRevealsBattery() {
        let position = Position(fen: "4k3/8/8/3p4/8/8/3R4/3QK3")!
        #expect(position.attackers(of: .d5, by: .white) == [.d2, .d1])
        #expect(position.attackers(of: .d5, by: .white, xRay: false) == [.d2])
    }

    @Test func xRayOnlyLooksBehindAttackers() {
        let position = Position(fen: "4k3/8/8/3p4/8/3N4/3R4/4K3")!
        #expect(position.attackers(of: .d5, by: .white) == [])
    }

    @Test func defendersAreOwnPiecesReachingTheSquare() {
        let position = Position(fen: "3rk3/8/8/3p4/8/8/8/3RK3")!
        #expect(position.defenders(of: .d5) == [.d8])
        #expect(position.defenders(of: .d1) == [.e1])
        #expect(position.defenders(of: .e4) == [])
    }

    @Test func defendersIncludeBatteries() {
        let position = Position(fen: "3qk3/3r4/8/3p4/8/8/8/4K3")!
        #expect(position.defenders(of: .d5) == [.d7, .d8])
        #expect(position.defenders(of: .d5, xRay: false) == [.d7])
    }
}
