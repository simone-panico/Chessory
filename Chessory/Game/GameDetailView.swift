import ChessRules
import ChessnutProtocol
import SwiftData
import SwiftUI

struct GameDetailView: View {
    let game: SavedGame
    @State private var replay: Game?
    @State private var review: GameReview?
    @State private var reviewer: GameReviewer?
    @State private var analysis: EngineAnalysis?
    @State private var ply = 0
    @State private var exploration: Game?
    @State private var isFlipped = false
    @State private var isReportPresented = false
    @State private var isPlayersPresented = false
    @State private var isWide = false

    private var isFinished: Bool {
        game.result != .ongoing
    }

    private var branch: Int? {
        guard let replay, let exploration else { return nil }
        return zip(exploration.plies, replay.plies).prefix { $0.move == $1.move }.count
    }

    private var gamePly: Int {
        min(ply, branch ?? ply)
    }

    private var players: GamePlayers {
        game.players
    }

    private var isEditable: Bool {
        game.modelContext != nil
    }

    private var ending: String? {
        if game.result == .ongoing { return "Unfinished" }
        if game.isTimeForfeit { return "Time out" }
        guard let replay else { return nil }
        if replay.result == game.result {
            return game.result == .draw ? "Stalemate" : "Checkmate"
        }
        guard !game.isImported else { return nil }
        return game.result == .draw ? "Draw agreed" : "Resignation"
    }

    private var resultCaption: String {
        guard let ending else { return subtitle }
        return [ending, game.timeControl?.label].compactMap { $0 }.joined(separator: " · ")
    }

    private var subtitle: String {
        let date = game.date.formatted(.gameDate)
        return [game.isImported ? "Imported" : nil, date, game.timeControl?.label].compactMap { $0 }.joined(separator: " · ")
    }

    private var caption: String {
        players.isEmpty ? subtitle : resultCaption
    }

    var body: some View {
        ZStack {
            if let replay {
                content(replay)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .detectsWideLayout($isWide)
        .background(Color(.secondarySystemBackground))
        .navigationTitle(game.title)
        .navigationSubtitle(caption)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: isWide ? .title : nil)
        .hidesTabBar()
        .background(SwipeBackDisabler())
        .toolbar {
            if !isWide {
                ToolbarItem(placement: .principal) {
                    titleButton
                }
            }
            ToolbarItemGroup {
                Button("Flip board", systemImage: "arrow.up.arrow.down") {
                    isFlipped.toggle()
                }
                if review != nil {
                    Button("Game report", systemImage: "chart.bar.doc.horizontal") {
                        isReportPresented = true
                    }
                }
            }
        }
        .sheet(isPresented: $isPlayersPresented) {
            GamePlayersSheet(game: game)
        }
        .sheet(isPresented: $isReportPresented) {
            if let review {
                GameReportView(review: review, players: players, winner: game.result.winner, onSelect: jump)
            }
        }
        .task {
            let replay = Game(san: game.moves)
            ply = replay.plies.count
            self.replay = replay
            review = game.review
            guard isFinished else { return }
            if review == nil, !replay.plies.isEmpty {
                let reviewer = GameReviewer(game: replay)
                self.reviewer = reviewer
                if let result = await reviewer.review() {
                    review = result
                    game.review = result
                }
                self.reviewer = nil
            }
            analysis = EngineAnalysis()
        }
    }

    @ViewBuilder
    private var titleMenu: some View {
        if isEditable {
            Button("Edit players", systemImage: "person.2") {
                isPlayersPresented = true
            }
        }
        ShareLink("Share PGN", item: game.pgn)
    }

    private var titleButton: some View {
        Menu {
            titleMenu
        } label: {
            HStack(spacing: 6) {
                if players.isEmpty {
                    Text(game.title)
                        .font(.headline)
                } else {
                    playersHeader
                }
                Image(systemName: "chevron.down.circle.fill")
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
    }

    private var columnTitle: some View {
        VStack(spacing: 2) {
            titleButton
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding([.horizontal, .top])
    }

    private var playersHeader: some View {
        HStack(spacing: 8) {
            headerAvatar(.white)
            Text(game.result.score)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
            headerAvatar(.black)
        }
    }

    private func headerAvatar(_ side: PieceColor) -> some View {
        let winner = game.result.winner
        return PlayerAvatar(player: players[side], size: 24, isWinner: side == winner)
            .opacity(side == winner?.opponent ? 0.5 : 1)
    }

    private func content(_ replay: Game) -> some View {
        let line = exploration ?? replay
        let classifications = classifications(in: line)
        let current = ply == 0 ? nil : line.plies[ply - 1]
        let state = current?.state ?? line.start
        let engineLine = analysis?.line(at: state)
        let classification = ply > 0 ? classifications[ply - 1] : nil
        let board = BoardView(state: state, lastMove: current?.move, arrow: engineLine?.bestMove, badge: classification, isFlipped: isFlipped) { move in
            play(move, replay: replay)
        }
        .equatable()
        .layoutPriority(1)
        let infoPanel = infoPanel(current: current, classification: classification, engineLine: engineLine, state: state)
        let bottomBar = VStack(spacing: 12) {
            ReviewClocks(game: game, ply: gamePly, sideToMove: state.sideToMove)
            backToGameSpace
            MoveControls(plies: line.plies, ply: $ply, classifications: classifications, branch: branch)
        }
        return GeometryReader { proxy in
            if proxy.size.width > proxy.size.height {
                HStack(spacing: 0) {
                    board
                        .padding(.top, isFinished ? EvalBar.height : 0)
                        .overlay(alignment: .top) {
                            if isFinished {
                                EvalBar(score: engineLine?.score, state: state)
                            }
                        }
                    VStack(spacing: 0) {
                        columnTitle
                        infoPanel
                        VStack(spacing: 12) {
                            ReviewClocks(game: game, ply: gamePly, sideToMove: state.sideToMove)
                            moveList(line, classifications: classifications)
                            MoveControls(plies: line.plies, ply: $ply, classifications: classifications, branch: branch, showsStrip: false)
                                .overlay {
                                    backToGameButton
                                }
                        }
                        .padding([.horizontal, .bottom])
                    }
                    .frame(minWidth: WideLayout.sideColumnMinWidth)
                }
            } else {
                VStack(spacing: 0) {
                    if isFinished {
                        EvalBar(score: engineLine?.score, state: state)
                    }
                    infoPanel
                    board
                    bottomBar
                        .padding()
                }
            }
        }
        .task(id: analysis == nil ? nil : state) {
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            await analysis?.analyze(state)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: state)
    }

    @ViewBuilder
    private func infoPanel(current: Game.Ply?, classification: MoveClassification?, engineLine: EngineLine?, state: GameState) -> some View {
        if reviewer != nil || analysis != nil {
            ReviewInfoPanel(
                reviewer: reviewer,
                review: review,
                current: current,
                classification: classification,
                engineLine: engineLine,
                state: state,
                marker: gamePly,
                onSelect: jump
            )
            .padding(.vertical, 12)
        }
    }

    private var backToGameSpace: some View {
        Color.clear
            .overlay {
                backToGameButton
            }
    }

    private var backToGameButton: some View {
        ZStack {
            if exploration != nil {
                Button {
                    jump(to: gamePly)
                } label: {
                    Label("Back to game", systemImage: "arrow.uturn.backward")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: exploration == nil)
    }

    private func moveList(_ line: Game, classifications: [MoveClassification?]) -> some View {
        MoveList(
            moves: line.plies.map(\.san),
            clocks: exploration == nil ? game.clocks : Array(game.clocks.prefix(branch ?? 0)),
            result: exploration == nil ? game.result : .ongoing,
            classifications: classifications,
            current: ply,
            branch: branch
        ) { target in
            ply = target
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color(.tertiarySystemBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    private func classifications(in line: Game) -> [MoveClassification?] {
        let reviewed = exploration == nil ? line.plies.count : branch ?? 0
        let known = (0 ..< reviewed).map { review?.moves[$0] }
        return MoveClassifier.reviewedMoves(in: line, known: known) { analysis?.line(at: $0) }.map { $0?.classification }
    }

    private func play(_ move: Move, replay: Game) {
        var line = exploration ?? replay
        while line.plies.count > ply {
            line.takeBack()
        }
        line.play(move)
        ply += 1
        exploration = replay.plies.starts(with: line.plies) ? nil : line
    }

    private func jump(to target: Int) {
        exploration = nil
        ply = target
    }
}
