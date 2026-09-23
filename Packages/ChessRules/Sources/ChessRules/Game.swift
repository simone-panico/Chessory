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

    public var state: GameState {
        plies.last?.state ?? start
    }

    public var sanMoves: [String] {
        plies.map(\.san)
    }

    public var result: GameResult {
        state.result
    }

    public mutating func observe(_ position: Position) {
        let current = state
        if position == current.position {
            return
        }
        if position == start.position, !plies.isEmpty {
            reset()
            return
        }
        if let previous = previousState, position == previous.position {
            takeBack()
            return
        }
        guard let move = current.legalMoves.first(where: { current.applying($0).position == position }) else { return }
        play(move)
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

    private var previousState: GameState? {
        guard !plies.isEmpty else { return nil }
        return plies.dropLast().last?.state ?? start
    }
}
