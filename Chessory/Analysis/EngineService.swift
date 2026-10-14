import ChessRules
import StockfishEngine

actor EngineService {
    static let shared = EngineService()
    static let depth = 16
    private static let minimumDepth = 8

    private lazy var stockfish = Stockfish(multiPV: 2)
    private var threads = 1
    private var cache: [String: EngineLine] = [:]
    private var backlog: [GameState] = []
    private var isDraining = false
    private var foregroundSearches = 0

    func cachedLine(at state: GameState) -> EngineLine? {
        cache[state.fen]
    }

    func evaluate(_ state: GameState) {
        guard (cache[state.fen]?.depth ?? 0) < Self.depth, !backlog.contains(state), !state.legalMoves.isEmpty else { return }
        backlog.append(state)
        drain()
    }

    func line(at state: GameState, threads: Int) async -> EngineLine? {
        if let cached = cache[state.fen], cached.depth >= Self.depth {
            return cached
        }
        foregroundSearches += 1
        defer {
            foregroundSearches -= 1
            drain()
        }
        return await search(state, threads: threads)
    }

    func lines(at state: GameState) -> AsyncStream<EngineLine> {
        AsyncStream { continuation in
            if let cached = cache[state.fen], cached.depth >= Self.depth {
                continuation.yield(cached)
                continuation.finish()
                return
            }
            let task = Task {
                foregroundSearches += 1
                _ = await search(state, threads: 1) { continuation.yield($0) }
                foregroundSearches -= 1
                continuation.finish()
                drain()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func drain() {
        guard !isDraining, foregroundSearches == 0 else { return }
        isDraining = true
        Task {
            while foregroundSearches == 0, !backlog.isEmpty {
                let state = backlog.removeFirst()
                if let line = await search(state, threads: 1), line.depth < Self.depth {
                    backlog.append(state)
                }
            }
            isDraining = false
        }
    }

    private func search(_ state: GameState, threads: Int, onLine: (EngineLine) -> Void = { _ in }) async -> EngineLine? {
        if self.threads != threads {
            stockfish.setThreads(threads)
            self.threads = threads
        }
        let fen = state.fen
        guard let evaluations = try? stockfish.analyze(fen: fen, depth: Self.depth) else { return nil }
        for await evaluation in evaluations {
            guard evaluation.depth >= max(Self.minimumDepth, cache[fen]?.depth ?? 0) else { continue }
            let line: EngineLine? = switch evaluation.rank {
            case 1: EngineLine(evaluation, at: state)
            case 2: cache[fen]?.adding(secondLine: evaluation)
            default: nil
            }
            guard let line else { continue }
            if cache.count > 2000 {
                cache.removeAll()
            }
            cache[fen] = line
            onLine(line)
        }
        return cache[fen]
    }
}
