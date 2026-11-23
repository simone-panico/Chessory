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

    private struct Switch {
        let times: Times
        var instant: ContinuousClock.Instant
        let from: PieceColor?
        let to: PieceColor
    }

    var timeControl: TimeControl {
        didSet {
            UserDefaults.standard.set(timeControl.rawValue, forKey: TimeControl.storageKey)
            reset()
        }
    }

    private(set) var phase = Phase.idle
    private(set) var topSide = PieceColor.black
    private(set) var lowTimeWarning: PieceColor?
    private(set) var switchCount = 0
    private var times: Times
    private var deadline: ContinuousClock.Instant?
    @ObservationIgnored private var lastSwitch: Switch?
    @ObservationIgnored private var pausedAt: ContinuousClock.Instant?
    @ObservationIgnored private var countdownTask: Task<Void, Never>?

    static let lowTimeThreshold = Duration.seconds(10)

    init() {
        let timeControl = UserDefaults.standard.string(forKey: TimeControl.storageKey)
            .flatMap(TimeControl.init(rawValue:)) ?? .default
        self.timeControl = timeControl
        times = Times(timeControl.base)
    }

    var runningSide: PieceColor? {
        if case .running(let side) = phase { side } else { nil }
    }

    var isRunning: Bool {
        runningSide != nil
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

    func start(_ side: PieceColor, at instant: ContinuousClock.Instant = .now) {
        guard phase == .idle else { return }
        lastSwitch = Switch(times: times, instant: instant, from: nil, to: side)
        run(side, from: instant)
        switchCount += 1
    }

    func swapSides() {
        topSide = topSide.opponent
    }

    func resetSides() {
        topSide = .black
    }

    func tap(_ side: PieceColor, at instant: ContinuousClock.Instant = .now) {
        guard phase == .running(side) else { return }
        settle(side, at: instant)
        if times[side] == .zero {
            flag(side)
        } else {
            lastSwitch = Switch(times: times, instant: instant, from: side, to: side.opponent)
            times[side] += timeControl.increment
            run(side.opponent, from: instant)
            switchCount += 1
        }
    }

    func undoLastSwitch() {
        guard let lastSwitch, phase == .running(lastSwitch.to) else { return }
        self.lastSwitch = nil
        times = lastSwitch.times
        if let side = lastSwitch.from {
            run(side, from: lastSwitch.instant)
        } else {
            stop(at: .idle)
        }
        switchCount += 1
    }

    func pause() {
        guard case .running(let side) = phase else { return }
        settle(side)
        pausedAt = .now
        phase = times[side] == .zero ? .flagged(side) : .paused(side)
    }

    func resume() {
        guard case .paused(let side) = phase else { return }
        if let pausedAt {
            lastSwitch?.instant += .now - pausedAt
        }
        pausedAt = nil
        run(side)
    }

    func reset() {
        lastSwitch = nil
        times = Times(timeControl.base)
        stop(at: .idle)
    }

    private func stop(at phase: Phase) {
        countdownTask?.cancel()
        deadline = nil
        lowTimeWarning = nil
        self.phase = phase
    }

    private func run(_ side: PieceColor, from instant: ContinuousClock.Instant = .now) {
        let deadline = instant + times[side]
        self.deadline = deadline
        phase = .running(side)
        lowTimeWarning = nil
        countdownTask?.cancel()
        countdownTask = Task {
            let warning = deadline - Self.lowTimeThreshold
            if warning > .now {
                try? await Task.sleep(until: warning, tolerance: .zero, clock: .continuous)
                guard !Task.isCancelled, self.deadline == deadline, case .running = phase else { return }
                lowTimeWarning = side
            }
            try? await Task.sleep(until: deadline, tolerance: .zero, clock: .continuous)
            guard !Task.isCancelled, self.deadline == deadline, case .running(let side) = phase else { return }
            flag(side)
        }
    }

    private func flag(_ side: PieceColor) {
        times[side] = .zero
        stop(at: .flagged(side))
    }

    private func settle(_ side: PieceColor, at instant: ContinuousClock.Instant = .now) {
        if let deadline {
            times[side] = max(.zero, deadline - instant)
        }
        countdownTask?.cancel()
        deadline = nil
    }
}
