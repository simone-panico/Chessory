import ChessnutProtocol
import ChessRules
import SwiftUI

struct TVLiveGameView: View {
    @State private var feed: LiveGameFeed
    @State private var analysis = EngineAnalysis()
    @State private var viewedPly: Int?
    @State private var isFlipped = false
    @AppStorage(SettingsKey.liveBestMoveArrow) private var showsBestMove = true

    private struct AnalysisKey: Equatable {
        let state: GameState
        let plies: Int
    }

    init(snapshot: LiveSnapshot) {
        _feed = State(initialValue: LiveGameFeed(snapshot: snapshot))
    }

    private var currentPly: Int {
        let count = feed.game.plies.count
        return min(viewedPly ?? count, count)
    }

    private var plySelection: Binding<Int> {
        Binding {
            currentPly
        } set: { target in
            viewedPly = target == feed.game.plies.count ? nil : target
        }
    }

    private var caption: String {
        let snapshot = feed.snapshot
        if feed.isOver { return feed.ending }
        if feed.isStale { return "Connection lost" }
        return ["Move \(snapshot.moveNumber)", snapshot.timeControl?.label].compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        let game = feed.game
        let ply = currentPly
        let current = ply == 0 ? nil : game.plies[ply - 1]
        let state = current?.state ?? game.start
        content(state, lastMove: current?.move)
            .onPlayPauseCommand {
                viewedPly = nil
            }
            .task {
                await feed.follow()
            }
            .task(id: feed.snapshot.isIdle ? nil : AnalysisKey(state: state, plies: game.plies.count)) {
                try? await Task.sleep(for: .milliseconds(200))
                guard !Task.isCancelled, !feed.snapshot.isIdle else { return }
                await analysis.analyze(state)
                for position in game.positions.reversed() where !position.legalMoves.isEmpty {
                    guard !Task.isCancelled else { return }
                    await analysis.analyze(position)
                }
            }
            .onChange(of: feed.snapshot.gameID) {
                viewedPly = nil
            }
    }

    @ViewBuilder
    private func content(_ state: GameState, lastMove: Move?) -> some View {
        if feed.snapshot.isIdle {
            ContentUnavailableView(
                "No live game",
                systemImage: "dot.radiowaves.left.and.right",
                description: Text("\(feed.snapshot.playerName) isn't playing right now. The game appears here as soon as it starts.")
            )
        } else {
            let moves = MoveClassifier.reviewedMoves(in: feed.game, line: analysis.line(at:))
            let classifications = moves.map { $0?.classification }
            let classification = currentPly == 0 ? nil : classifications[currentPly - 1]
            let line = analysis.line(at: state)
            let evaluations = analysis.evaluations(in: feed.game)
            let topSide: PieceColor = isFlipped ? .white : .black
            let sanMoves = feed.game.sanMoves
            TVBoardStage(
                state: state,
                lastMove: lastMove,
                arrow: showsBestMove ? line?.bestMove : nil,
                badge: classification,
                score: line?.score,
                isFlipped: isFlipped
            ) {
                VStack(alignment: .leading, spacing: 28) {
                    header
                    playerRow(topSide, position: state.position, moves: moves)
                    EvaluationGraph(points: evaluations, count: evaluations.count, classifications: classifications, marker: currentPly, cornerRadius: 20)
                        .frame(maxHeight: .infinity)
                    TVMovePanel(moves: sanMoves, ply: currentPly, classification: classification, engineLine: line, state: state)
                    TVMoveStrip(moves: sanMoves, classifications: classifications, ply: plySelection)
                    controls
                    playerRow(topSide.opponent, position: state.position, moves: moves)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 16) {
                if feed.isLive {
                    TVLiveBadge()
                }
                Text(feed.snapshot.title)
                    .font(.title3.bold())
            }
            Text(caption)
                .font(.callout)
                .foregroundStyle(feed.isStale && !feed.isOver ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
        }
        .lineLimit(1)
    }

    private var controls: some View {
        HStack(spacing: 24) {
            if feed.isOver, let game = feed.finishedGame {
                NavigationLink(value: game) {
                    Label("Open review", systemImage: "chart.bar.doc.horizontal")
                }
            } else if viewedPly != nil, !feed.isOver {
                Button("Back to live", systemImage: "dot.radiowaves.left.and.right") {
                    viewedPly = nil
                }
            }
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

    private func playerRow(_ side: PieceColor, position: Position, moves: [GameReview.Move?]) -> some View {
        let snapshot = feed.snapshot
        let isRunning = feed.isLive && snapshot.running == side
        return TVPlayerRow(
            side: side,
            players: snapshot.players,
            position: position,
            isRunning: isRunning,
            isWinner: snapshot.result.winner == side,
            accuracy: GameReview.accuracy(of: side, in: moves),
            remaining: snapshot.timeControl == nil ? nil : { date in
                snapshot.remaining(for: side, at: isRunning ? date : snapshot.updatedAt)
            }
        )
    }
}
