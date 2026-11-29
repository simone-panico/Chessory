import ChessRules
import ChessnutKit
import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class GameRecorder {
    enum PressBlock {
        case noMove, boardMismatch

        var hint: String {
            switch self {
            case .noMove: "Make your move first"
            case .boardMismatch: "Board doesn't match the game"
            }
        }
    }

    private enum Ending {
        case resigned(PieceColor)
        case drawAgreed
    }

    private struct PendingSwitch {
        let plies: Int
        let side: PieceColor
        let since: ContinuousClock.Instant
    }

    private static let automaticClockKey = "automaticClock"
    private static let switchDelayKey = "automaticClockDelay"

    private(set) var game = Game()
    private(set) var clocks: [Duration] = []
    let clock = ChessClock()
    var tags = PGNTags(event: "Casual game")
    var topPlayer: Player?
    var bottomPlayer: Player?
    private(set) var boardPosition: Position?
    private(set) var lastGameID: UUID?
    var isAutomaticClock: Bool {
        didSet {
            UserDefaults.standard.set(isAutomaticClock, forKey: Self.automaticClockKey)
        }
    }
    var switchDelayMilliseconds: Int {
        didSet {
            UserDefaults.standard.set(switchDelayMilliseconds, forKey: Self.switchDelayKey)
        }
    }
    @ObservationIgnored private var id = UUID()
    @ObservationIgnored private var isSaved = false
    @ObservationIgnored private var pendingSwitch: PendingSwitch?
    @ObservationIgnored private var switchedPlies: [Game.Ply] = []
    @ObservationIgnored private var settleTask: Task<Void, Never>?
    private var ending: Ending?

    init() {
        isAutomaticClock = UserDefaults.standard.bool(forKey: Self.automaticClockKey)
        switchDelayMilliseconds = UserDefaults.standard.object(forKey: Self.switchDelayKey) as? Int ?? 150
        stamp()
    }

    var sanMoves: [String] { game.sanMoves }
    var isEmpty: Bool { game.plies.isEmpty && clock.phase == .idle }
    var isBoardMissing: Bool { boardPosition == nil }
    private var isTimed: Bool { clock.phase != .idle }

    var result: GameResult {
        if let loser = clock.flagged {
            return loser == .white ? .blackWins : .whiteWins
        }
        switch ending {
        case .resigned(let side): return side == .white ? .blackWins : .whiteWins
        case .drawAgreed: return .draw
        case nil: return game.result
        }
    }

    var isOver: Bool { result != .ongoing }

    var players: GamePlayers {
        var players = GamePlayers()
        players[clock.topSide] = topPlayer
        players[clock.topSide.opponent] = bottomPlayer
        return players
    }

    var summary: String? {
        let players = players
        if let loser = clock.flagged {
            return "\(players.name(of: loser.opponent)) wins on time"
        }
        switch ending {
        case .resigned(let side): return "\(players.name(of: side)) resigned, \(players.name(of: side.opponent)) wins"
        case .drawAgreed: return "Draw agreed"
        case nil: break
        }
        switch game.result {
        case .whiteWins: return "Checkmate, \(players.name(of: .white)) wins"
        case .blackWins: return "Checkmate, \(players.name(of: .black)) wins"
        case .draw: return "Stalemate"
        case .ongoing: return nil
        }
    }

    var pgn: String {
        var tags = tags
        let players = players
        tags.white = players.white?.name ?? tags.white
        tags.black = players.black?.name ?? tags.black
        if isTimed {
            tags.timeControl = clock.timeControl.rawValue
        }
        if clock.flagged != nil {
            tags.termination = "time forfeit"
        }
        return game.pgn(tags: tags, result: result, clocks: isTimed ? clocks : [])
    }

    func liveSnapshot(by player: Player) -> LiveSnapshot {
        LiveSnapshot(
            playerID: player.id,
            playerName: player.name,
            gameID: id,
            moves: sanMoves,
            players: players,
            timeControl: isTimed ? clock.timeControl : nil,
            white: clock.remaining(for: .white),
            black: clock.remaining(for: .black),
            running: clock.runningSide,
            result: result,
            updatedAt: .now
        )
    }

    func observe(_ position: Position?) {
        let previous = boardPosition
        boardPosition = position
        guard let position else { return }
        guard !isOver else {
            if position == game.start.position {
                reset()
            }
            return
        }
        var next = game
        let played = next.observe(position, maxTakeback: isAutomaticClock ? 1 : .max) != nil
        if played, !mayMove(next.state.sideToMove.opponent) { return }
        let changed = next != game
        if changed, let pendingSwitch, pendingSwitch.plies >= switchedPlies.count, next.plies.count > pendingSwitch.plies {
            applyPendingSwitch()
        }
        game = next
        clocks.removeSubrange((game.plies.count - (played ? 1 : 0))...)
        if played {
            clocks.append(clock.remaining(for: game.state.sideToMove.opponent))
            evaluateInBackground()
        }
        if isOver {
            clock.pause()
        } else if changed, isAutomaticClock {
            pendingSwitch = PendingSwitch(plies: game.plies.count, side: game.state.sideToMove, since: .now)
        } else if let pending = pendingSwitch, previous != position, position == game.state.position {
            pendingSwitch = PendingSwitch(plies: pending.plies, side: pending.side, since: .now)
        }
        scheduleSwitch()
    }

    private func scheduleSwitch() {
        settleTask?.cancel()
        guard pendingSwitch != nil else { return }
        let delay = Duration.milliseconds(switchDelayMilliseconds)
        settleTask = Task {
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled, boardPosition == game.state.position else { return }
            applyPendingSwitch()
        }
    }

    private func applyPendingSwitch() {
        guard let pendingSwitch else { return }
        self.pendingSwitch = nil
        guard isAutomaticClock, !isOver else { return }
        if !game.plies.starts(with: switchedPlies) {
            clock.undoLastSwitch()
        }
        switch clock.phase {
        case .idle where pendingSwitch.plies > 0:
            let mover = pendingSwitch.side.opponent
            clock.start(mover, at: pendingSwitch.since)
            switchClock(from: mover, at: pendingSwitch.since)
        case .running(let side) where side != pendingSwitch.side:
            switchClock(from: side, at: pendingSwitch.since)
        default:
            break
        }
        switchedPlies = game.plies
    }

    func pauseClock() {
        applyPendingSwitch()
        clock.pause()
    }

    private func evaluateInBackground() {
        let positions = [game.start, game.state]
        Task {
            for position in positions {
                await EngineService.shared.evaluate(position)
            }
        }
    }

    func resign(_ side: PieceColor) {
        ending = .resigned(side)
        clock.pause()
    }

    func agreeDraw() {
        ending = .drawAgreed
        clock.pause()
    }

    @discardableResult
    func startClock() -> PressBlock? {
        guard clock.phase == .idle else { return nil }
        if let block = pressBlock(for: game.state.sideToMove.opponent) {
            return block
        }
        clock.start(game.state.sideToMove)
        return nil
    }

    @discardableResult
    func tap(_ side: PieceColor) -> PressBlock? {
        if clock.phase == .idle {
            let mover = game.state.sideToMove
            if isAutomaticClock {
                return side == mover ? .noMove : startClock()
            }
            if let block = startClock() {
                return block
            }
            if side == mover {
                clock.swapSides()
            }
            return nil
        }
        guard clock.phase == .running(side) else { return nil }
        if let block = pressBlock(for: side) {
            return block
        }
        switchClock(from: side)
        observe(boardPosition)
        return nil
    }

    private func switchClock(from side: PieceColor, at instant: ContinuousClock.Instant = .now) {
        clock.tap(side, at: instant)
        if game.state.sideToMove == side.opponent, !clocks.isEmpty {
            clocks[clocks.count - 1] = clock.remaining(for: side)
        }
    }

    private func pressBlock(for side: PieceColor) -> PressBlock? {
        guard let boardPosition else { return nil }
        let state = game.state
        if boardPosition == state.position {
            return clock.isRunning && state.sideToMove == side ? .noMove : nil
        }
        let isEarlyReply = clock.isRunning && state.sideToMove == side.opponent
            && state.legalMoves.contains { state.applying($0).position == boardPosition }
        return isEarlyReply ? nil : .boardMismatch
    }

    private func mayMove(_ side: PieceColor) -> Bool {
        switch clock.phase {
        case .idle: true
        case .running(let running): isAutomaticClock || running == side
        case .paused, .flagged: false
        }
    }

    func save(in context: ModelContext) {
        guard !isSaved, !game.plies.isEmpty else { return }
        let saved = SavedGame(id: id)
        saved.result = result
        saved.isTimeForfeit = clock.flagged != nil
        saved.timeControl = isTimed ? clock.timeControl : nil
        saved.moves = sanMoves
        saved.clocks = isTimed ? clocks : []
        saved.pgn = pgn
        saved.players = players
        context.insert(saved)
        lastGameID = id
        isSaved = true
    }

    func end(in context: ModelContext) {
        save(in: context)
        reset()
    }

    func swapPlayers() {
        (topPlayer, bottomPlayer) = (bottomPlayer, topPlayer)
    }

    func reset() {
        settleTask?.cancel()
        pendingSwitch = nil
        switchedPlies = []
        game.reset()
        clocks.removeAll()
        clock.reset()
        if isAutomaticClock, clock.topSide == .white {
            swapPlayers()
            clock.resetSides()
        }
        ending = nil
        stamp()
        id = UUID()
        isSaved = false
    }

    private func stamp() {
        let now = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: .now)
        tags.date = String(format: "%04d.%02d.%02d", now.year!, now.month!, now.day!)
        tags.time = String(format: "%02d:%02d:%02d", now.hour!, now.minute!, now.second!)
    }
}
