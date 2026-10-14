import CStockfish
import Foundation
import Synchronization

public struct Evaluation: Sendable, Equatable {
    public enum Score: Sendable, Equatable {
        case centipawns(Int)
        case mate(in: Int)
    }

    public let depth: Int
    public let rank: Int
    public let score: Score
    public let principalVariation: [String]
}

public struct InvalidPosition: Error, Equatable {
    public let fen: String
}

public final class Stockfish {
    private let engine: OpaquePointer
    private let output: Unmanaged<Output>

    public init(threads: Int = 1, hashMegabytes: Int = 16, multiPV: Int = 1) {
        let networkDirectory = Bundle.module.url(forResource: "Network", withExtension: nil)!
        let output = Unmanaged.passRetained(Output())
        self.output = output
        engine = sf_create(
            networkDirectory.path,
            output.toOpaque(),
            { context, depth, rank, isMate, value, pv in
                let evaluation = Evaluation(
                    depth: Int(depth),
                    rank: Int(rank),
                    score: isMate ? .mate(in: Int(value)) : .centipawns(Int(value)),
                    principalVariation: String(cString: pv!).split(separator: " ").map(String.init)
                )
                Output.from(context).yield(evaluation)
            },
            { context in Output.from(context).finish() }
        )
        sf_set_option(engine, "Threads", String(threads))
        sf_set_option(engine, "Hash", String(hashMegabytes))
        sf_set_option(engine, "MultiPV", String(multiPV))
    }

    deinit {
        sf_destroy(engine)
        output.release()
    }

    public func analyze(fen: String, depth: Int) throws(InvalidPosition) -> AsyncStream<Evaluation> {
        guard sf_set_position(engine, fen) else { throw InvalidPosition(fen: fen) }
        let (stream, continuation) = AsyncStream<Evaluation>.makeStream()
        output.takeUnretainedValue().start(continuation)
        sf_go_depth(engine, Int32(depth))
        return stream
    }

    public func stop() {
        sf_stop(engine)
    }

    public func setThreads(_ count: Int) {
        sf_set_option(engine, "Threads", String(count))
    }
}

private final class Output: Sendable {
    private let continuation = Mutex<AsyncStream<Evaluation>.Continuation?>(nil)

    static func from(_ context: UnsafeMutableRawPointer?) -> Output {
        Unmanaged<Output>.fromOpaque(context!).takeUnretainedValue()
    }

    func start(_ next: AsyncStream<Evaluation>.Continuation) {
        continuation.withLock {
            $0?.finish()
            $0 = next
        }
    }

    func yield(_ evaluation: Evaluation) {
        continuation.withLock { _ = $0?.yield(evaluation) }
    }

    func finish() {
        continuation.withLock {
            $0?.finish()
            $0 = nil
        }
    }
}
