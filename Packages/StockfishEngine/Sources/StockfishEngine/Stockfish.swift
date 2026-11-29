import CStockfish
import Foundation
import Synchronization

public struct Evaluation: Sendable, Equatable {
    public enum Score: Sendable, Equatable {
        case centipawns(Int)
        case mate(in: Int)
    }

    public let depth: Int
    public let multiPV: Int
    public let score: Score
    public let principalVariation: [String]
}

public struct InvalidPosition: Error {}

public final class Stockfish {
    private let engine: OpaquePointer
    private let output: Unmanaged<Output>

    public init(multiPV: Int = 1) {
        let networkDirectory = Bundle.module.url(forResource: "Network", withExtension: nil)!
        let output = Unmanaged.passRetained(Output())
        self.output = output
        engine = sf_create(
            networkDirectory.path,
            output.toOpaque(),
            { context, depth, multiPV, isMate, value, pv in
                let evaluation = Evaluation(
                    depth: Int(depth),
                    multiPV: Int(multiPV),
                    score: isMate ? .mate(in: Int(value)) : .centipawns(Int(value)),
                    principalVariation: String(cString: pv!).split(separator: " ").map(String.init)
                )
                Output.from(context).yield(evaluation)
            },
            { context in Output.from(context).finish() }
        )
        sf_set_option(engine, "MultiPV", String(multiPV))
    }

    deinit {
        sf_destroy(engine)
        output.release()
    }

    public func analyze(fen: String, depth: Int) throws(InvalidPosition) -> AsyncStream<Evaluation> {
        guard sf_set_position(engine, fen) else { throw InvalidPosition() }
        let (stream, continuation) = AsyncStream<Evaluation>.makeStream()
        output.takeUnretainedValue().start(continuation)
        sf_go_depth(engine, Int32(depth))
        return stream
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
