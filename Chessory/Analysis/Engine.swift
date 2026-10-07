import StockfishEngine

actor Engine {
    private lazy var stockfish = Stockfish(threads: 2)

    func analyze(fen: String, depth: Int) throws(InvalidPosition) -> AsyncStream<Evaluation> {
        try stockfish.analyze(fen: fen, depth: depth)
    }
}
