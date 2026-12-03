import ChessnutProtocol
import ChessRules
import SwiftUI

struct TVGameView: View {
    let game: SavedGame
    private let replay: Game
    private let players: GamePlayers
    private let review: GameReview?
    private let opening: String?
    @State private var ply: Int
    @State private var analysis = EngineAnalysis()
    @State private var isFlipped = false
    @State private var isPlaying = false
    @AppStorage(SettingsKey.liveBestMoveArrow) private var showsBestMove = true

    init(game: SavedGame) {
        self.game = game
        let replay = Game(san: game.moves)
        let review = game.review
        self.replay = replay
        players = game.players
        self.review = review
        opening = review?.opening ?? replay.plies.lazy.reversed().compactMap { OpeningBook.shared.name(of: $0.state) }.first
        _ply = State(initialValue: replay.plies.count)
    }

    private var title: String {
        players.isEmpty ? game.title : "\(players.name(of: .white)) vs \(players.name(of: .black))"
    }

    private var caption: String {
        [
            game.result == .ongoing ? nil : game.result.score,
            game.ending(in: replay),
            game.timeControl?.label,
            game.date.formatted(.dateTime.day().month().year()),
        ]
        .compactMap { $0 }
        .joined(separator: " · ")
    }

    private var reviewedMoves: [GameReview.Move?] {
        let known = review.map { Array($0.moves.prefix(replay.plies.count)).map(Optional.some) } ?? []
        return MoveClassifier.reviewedMoves(in: replay, known: known, line: analysis.line(at:))
    }

    var body: some View {
        let current = ply == 0 ? nil : replay.plies[ply - 1]
        let state = current?.state ?? replay.start
        let moves = reviewedMoves
        let classifications = moves.map { $0?.classification }
        let classification = ply == 0 ? nil : classifications[ply - 1]
        let line = analysis.line(at: state)
        let evaluations = review?.evaluations ?? analysis.evaluations(in: replay)
        let topSide: PieceColor = isFlipped ? .white : .black
        TVBoardStage(
            state: state,
            lastMove: current?.move,
            arrow: showsBestMove ? line?.bestMove : nil,
            badge: classification,
            score: line?.score,
            isFlipped: isFlipped
        ) {
            VStack(alignment: .leading, spacing: 28) {
                header
                playerRow(topSide, state: state, moves: moves)
                EvaluationGraph(points: evaluations, count: evaluations.count, classifications: classifications, marker: ply, cornerRadius: 20)
                    .frame(maxHeight: .infinity)
                TVMovePanel(moves: replay.sanMoves, ply: ply, classification: classification, engineLine: line, state: state)
                TVMoveStrip(moves: replay.sanMoves, classifications: classifications, ply: $ply)
                controls
                playerRow(topSide.opponent, state: state, moves: moves)
            }
        }
        .onPlayPauseCommand(perform: togglePlayback)
        .task(id: state) {
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            await analysis.analyze(state)
            guard review == nil else { return }
            for position in replay.positions.reversed() where !position.legalMoves.isEmpty {
                guard !Task.isCancelled else { return }
                await analysis.analyze(position)
            }
        }
        .task(id: isPlaying) {
            while isPlaying, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.5))
                guard isPlaying, !Task.isCancelled else { return }
                ply = min(ply + 1, replay.plies.count)
                if ply == replay.plies.count {
                    isPlaying = false
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.title3.bold())
            Text(caption)
                .font(.callout)
                .foregroundStyle(.secondary)
            if let opening {
                Text(opening)
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            }
        }
        .lineLimit(1)
    }

    private var controls: some View {
        HStack(spacing: 24) {
            Button(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill", action: togglePlayback)
            Button("Flip", systemImage: "arrow.up.arrow.down") {
                isFlipped.toggle()
            }
            Button("Best move", systemImage: showsBestMove ? "eye" : "eye.slash") {
                showsBestMove.toggle()
            }
        }
        .font(.callout)
        .lineLimit(1)
        .focusSection()
    }

    private func playerRow(_ side: PieceColor, state: GameState, moves: [GameReview.Move?]) -> some View {
        let remaining = game.remaining(for: side, at: ply)
        return TVPlayerRow(
            side: side,
            players: players,
            position: state.position,
            isActive: state.sideToMove == side && state.result == .ongoing,
            isWinner: game.result.winner == side,
            accuracy: GameReview.accuracy(of: side, in: moves),
            remaining: remaining.map { remaining in { _ in remaining } }
        )
    }

    private func togglePlayback() {
        if !isPlaying, ply == replay.plies.count {
            ply = 0
        }
        isPlaying.toggle()
    }
}
