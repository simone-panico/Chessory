import ChessnutProtocol

public struct Game: Equatable, Sendable {
    public struct Ply: Equatable, Sendable {
        public let move: Move
        public let san: String
        public let state: GameState
    }

    public let start: GameState
    public private(set) var plies: [Ply]

    public init(start: GameState = .initial) {
        self.start = start
        plies = []
    }

    public init(start: GameState = .initial, san moves: [String]) {
        self.init(start: start)
        for san in moves {
            guard let move = state.move(san: san) else { break }
            play(move)
        }
    }

    public var state: GameState {
        plies.last?.state ?? start
    }

    public var sanMoves: [String] {
        plies.map(\.san)
    }

    public var result: GameResult {
        state.result
    }

    @discardableResult
    public mutating func observe(_ position: Position, maxTakeback: Int = .max) -> Move? {
        let history = [start] + plies.map(\.state)
        for index in history.indices.reversed() where index >= plies.count - maxTakeback {
            let state = history[index]
            if position == state.position {
                plies.removeSubrange(index...)
                return nil
            }
            let changes = position.changes(from: state.position)
            guard changes.lifted.count <= 2, changes.placed.count <= 2 else { continue }
            if let move = state.legalMoves.first(where: { state.applying($0).position == position }) {
                plies.removeSubrange(index...)
                play(move)
                return move
            }
        }
        return nil
    }

    public mutating func play(_ move: Move) {
        let current = state
        plies.append(Ply(move: move, san: current.san(for: move), state: current.applying(move)))
    }

    public mutating func takeBack() {
        _ = plies.popLast()
    }

    public mutating func reset() {
        plies.removeAll()
    }
}
