import ChessRules
import ChessnutProtocol
import Foundation
import Observation

@MainActor
@Observable
final class ChessClock {
    enum Phase: Equatable {
        case idle
        case running(PieceColor)
        case paused(PieceColor)
        case flagged(PieceColor)
    }

    private struct Times {
        var white: Duration
        var black: Duration

        init(_ base: Duration) {
            white = base
            black = base
        }

        subscript(side: PieceColor) -> Duration {
            get { side == .white ? white : black }
            set {
                if side == .white {
                    white = newValue
                } else {
                    black = newValue
                }
            }
        }
    }

    var timeControl: TimeControl {
        didSet {
            UserDefaults.standard.set(timeControl.rawValue, forKey: TimeControl.storageKey)
            reset()
        }
    }

    private(set) var phase = Phase.idle
    private var times: Times
    private var deadline: ContinuousClock.Instant?
    @ObservationIgnored private var flagTask: Task<Void, Never>?

    init() {
        let timeControl = UserDefaults.standard.string(forKey: TimeControl.storageKey)
            .flatMap(TimeControl.init(rawValue:)) ?? .default
        self.timeControl = timeControl
        times = Times(timeControl.base)
    }

    var isRunning: Bool {
        if case .running = phase { true } else { false }
    }

    var flagged: PieceColor? {
        if case .flagged(let side) = phase { side } else { nil }
    }

    func remaining(for side: PieceColor) -> Duration {
        if case .running(side) = phase, let deadline {
            return max(.zero, deadline - .now)
        }
        return times[side]
    }

    func start(_ side: PieceColor) {
        guard phase == .idle else { return }
        run(side)
    }

    func tap(_ side: PieceColor) {
        switch phase {
        case .idle:
            run(side.opponent)
        case .running(side):
            settle(side)
            if times[side] == .zero {
                flag(side)
            } else {
                times[side] += timeControl.increment
                run(side.opponent)
            }
        default:
            break
        }
    }

    func pause() {
        guard case .running(let side) = phase else { return }
        settle(side)
        phase = times[side] == .zero ? .flagged(side) : .paused(side)
    }

    func resume() {
        guard case .paused(let side) = phase else { return }
        run(side)
    }

    func reset() {
        flagTask?.cancel()
        deadline = nil
        times = Times(timeControl.base)
        phase = .idle
    }

    private func run(_ side: PieceColor) {
        let deadline = ContinuousClock.now + times[side]
        self.deadline = deadline
        phase = .running(side)
        flagTask?.cancel()
        flagTask = Task {
            try? await Task.sleep(until: deadline, tolerance: .zero, clock: .continuous)
            guard self.deadline == deadline, case .running(let side) = phase else { return }
            flag(side)
        }
    }

    private func flag(_ side: PieceColor) {
        times[side] = .zero
        deadline = nil
        phase = .flagged(side)
    }

    private func settle(_ side: PieceColor) {
        times[side] = remaining(for: side)
        flagTask?.cancel()
        deadline = nil
    }
}
