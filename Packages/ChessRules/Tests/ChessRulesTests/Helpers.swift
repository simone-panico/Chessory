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
