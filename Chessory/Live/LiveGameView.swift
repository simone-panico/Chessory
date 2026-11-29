import ChessnutProtocol
import ChessRules
import SwiftUI

struct LiveGameView: View {
    @State private var feed: LiveGameFeed
    @State private var analysis = EngineAnalysis()
    @State private var viewedPly: Int?
    @State private var isFlipped = false
    @State private var isWide = false
    @AppStorage(SettingsKey.liveBestMoveArrow) private var showsBestMove = true

    private struct AnalysisKey: Equatable {
        let state: GameState
        let plies: Int
    }

    init(snapshot: LiveSnapshot) {
        _feed = State(initialValue: LiveGameFeed(snapshot: snapshot))
    }

    private var title: String {
        if feed.snapshot.isIdle { return feed.snapshot.playerName }
        if feed.isOver { return "Ended" }
        return feed.isStale ? "Offline" : "Live"
    }

    private var subtitle: String {
        let snapshot = feed.snapshot
        guard !snapshot.isIdle else { return "" }
        if feed.isOver { return ending }
        return ["Move \(snapshot.moveNumber)", snapshot.timeControl?.label].compactMap { $0 }.joined(separator: " · ")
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

    var body: some View {
        let game = feed.game
        let ply = currentPly
        let current = ply == 0 ? nil : game.plies[ply - 1]
        let state = current?.state ?? game.start
        let moves = MoveClassifier.reviewedMoves(in: game, line: analysis.line(at:))
        content(state, lastMove: current?.move, moves: moves)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .detectsWideLayout($isWide)
            .navigationTitle(title)
            .navigationSubtitle(subtitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: showsColumnTitle ? .title : nil)
            .hidesTabBar()
            .toolbar {
                if !showsColumnTitle {
                    ToolbarItem(placement: .principal) {
                        header
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Toggle("Best move", systemImage: "arrow.up.right", isOn: $showsBestMove)
                        .toggleStyle(.button)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Flip board", systemImage: "arrow.up.arrow.down") {
                        isFlipped.toggle()
                    }
                }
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
            .sensoryFeedback(.impact(weight: .medium), trigger: viewedPly)
    }

    private var showsColumnTitle: Bool {
        isWide && !feed.snapshot.isIdle
    }

    private var header: some View {
        HStack(spacing: 6) {
            if feed.isLive {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .foregroundStyle(.red)
                    .symbolEffect(.variableColor.iterative.reversing)
            }
            Text(title)
                .font(.headline)
        }
    }

    private var columnTitle: some View {
        VStack(spacing: 2) {
            header
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding([.horizontal, .top])
    }

    @ViewBuilder
    private func content(_ state: GameState, lastMove: Move?, moves: [GameReview.Move?]) -> some View {
        if feed.snapshot.isIdle {
            ContentUnavailableView(
                "No live game",
                systemImage: "dot.radiowaves.left.and.right",
                description: Text("\(feed.snapshot.playerName) isn't playing right now. The game appears here as soon as it starts.")
            )
        } else {
            let topSide: PieceColor = isFlipped ? .white : .black
            let classifications = moves.map { $0?.classification }
            let badge = currentPly == 0 ? nil : classifications[currentPly - 1]
            let line = analysis.line(at: state)
            let board = Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    BoardView(
                        state: state,
                        lastMove: lastMove,
                        arrow: showsBestMove ? line?.bestMove : nil,
                        badge: badge,
                        isFlipped: isFlipped
                    )
                    .equatable()
                }
            let evalBar = EvalBar(score: line?.score, state: state)
            if isWide {
                HStack(spacing: 0) {
                    board
                        .padding(.top, EvalBar.height)
                        .overlay(alignment: .top) {
                            evalBar
                        }
                        .layoutPriority(1)
                    VStack(spacing: 0) {
                        columnTitle
                        playerBar(topSide, position: state.position, moves: moves)
                        graph(classifications)
                            .frame(height: 120)
                            .padding(.horizontal)
                            .padding(.bottom, 12)
                        moveList(classifications)
                            .padding(.horizontal)
                        playerBar(topSide.opponent, position: state.position, moves: moves)
                        MoveControls(plies: feed.game.plies, ply: plySelection, classifications: classifications, showsStrip: false)
                            .overlay {
                                status
                                    .animation(.snappy, value: viewedPly == nil)
                            }
                            .padding([.horizontal, .bottom])
                    }
                    .frame(minWidth: WideLayout.sideColumnMinWidth)
                }
            } else {
                VStack(spacing: 0) {
                    playerBar(topSide, position: state.position, moves: moves)
                    evalBar
                    board
                        .layoutPriority(1)
                    playerBar(topSide.opponent, position: state.position, moves: moves)
                    graph(classifications)
                        .frame(minHeight: 80, maxHeight: 120)
                        .padding([.horizontal, .top])
                        .overlay(alignment: .bottom) {
                            statusOverlay
                        }
                    MoveControls(plies: feed.game.plies, ply: plySelection, classifications: classifications)
                        .padding()
                }
            }
        }
    }

    private func graph(_ classifications: [MoveClassification?]) -> some View {
        let evaluations = evaluations(in: feed.game)
        return EvaluationGraph(
            points: evaluations,
            count: evaluations.count,
            classifications: classifications,
            marker: currentPly,
            cornerRadius: 18
        ) { target in
            plySelection.wrappedValue = target
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(.separator)
        }
    }

    private func moveList(_ classifications: [MoveClassification?]) -> some View {
        MoveList(
            moves: feed.game.plies.map(\.san),
            result: feed.snapshot.result,
            classifications: classifications,
            current: currentPly
        ) { target in
            plySelection.wrappedValue = target
        }
        .listStyle(.plain)
        .clipShape(.rect(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(.separator)
        }
    }

    private var statusOverlay: some View {
        status
            .padding(.bottom, 8)
            .animation(.snappy, value: viewedPly == nil)
    }

    private func evaluations(in game: Game) -> [Double] {
        var last = 0.5
        return game.positions.map { state in
            if let points = analysis.line(at: state)?.score.expectedPoints ?? (state.legalMoves.isEmpty ? state.result.points(for: .white) : nil) {
                last = points
            }
            return last
        }
    }

    private func playerBar(_ side: PieceColor, position: Position, moves: [GameReview.Move?]) -> some View {
        let snapshot = feed.snapshot
        let isRunning = feed.isLive && snapshot.running == side
        return PlayerBar(
            side: side,
            players: snapshot.players,
            position: position,
            isRunning: isRunning,
            accuracy: GameReview.accuracy(of: side, in: moves),
            remaining: snapshot.timeControl == nil ? nil : { date in
                snapshot.remaining(for: side, at: isRunning ? date : snapshot.updatedAt)
            }
        )
    }

    @ViewBuilder
    private var status: some View {
        if feed.isOver {
            if let game = feed.finishedGame {
                NavigationLink(value: game) {
                    Label("Open review", systemImage: "chart.bar.doc.horizontal")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
            }
        } else if viewedPly != nil {
            Button {
                viewedPly = nil
            } label: {
                Label("Back to live", systemImage: "dot.radiowaves.left.and.right")
                    .font(.subheadline.weight(.semibold))
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .transition(.scale(scale: 0.8).combined(with: .opacity))
        } else if feed.isStale {
            Label("Connection lost", systemImage: "wifi.exclamationmark")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.orange)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .glassEffect()
        }
    }

    private var ending: String {
        let snapshot = feed.snapshot
        let players = snapshot.players
        guard let winner = snapshot.result.winner else {
            guard snapshot.result == .draw else { return "Game ended" }
            return feed.game.result == .draw ? "Stalemate" : "Draw agreed"
        }
        let name = players.name(of: winner)
        if feed.game.result == snapshot.result {
            return "Checkmate, \(name) wins"
        }
        if snapshot.timeControl != nil, snapshot.remaining(for: winner.opponent, at: snapshot.updatedAt) == .zero {
            return "\(name) wins on time"
        }
        return "\(players.name(of: winner.opponent)) resigned, \(name) wins"
    }
}

private extension Game {
    var positions: [GameState] {
        [start] + plies.map(\.state)
    }
}
