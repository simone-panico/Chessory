import ChessRules
import ChessnutProtocol

extension GameState {
    func playing(_ moves: String...) -> GameState {
        moves.reduce(self) { $0.applying(Move(uci: $1)!) }
    }
}

extension Game {
    mutating func observe(_ moves: String...) {
        for move in moves {
            observe(state.applying(Move(uci: move)!).position)
        }
    }

    mutating func play(_ moves: String...) {
        for move in moves {
            play(Move(uci: move)!)
        }
    }
}

func perft(_ state: GameState, depth: Int) -> Int {
    let moves = state.legalMoves
    if depth == 1 {
        return moves.count
    }
    return moves.reduce(0) { $0 + perft(state.applying($1), depth: depth - 1) }
}

let kiwipete = "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"

struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
