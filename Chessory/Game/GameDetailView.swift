import ChessRules
import ChessnutProtocol
import SwiftData
import SwiftUI

struct GameDetailView: View {
    private enum InfoPage: String, CaseIterable {
        case graph, move, summary
    }

    let game: SavedGame
    @AppStorage("reviewInfoPage") private var selectedPage = InfoPage.graph
    @State private var replay: Game?
    @State private var review: GameReview?
    @State private var reviewer: GameReviewer?
    @State private var analysis: EngineAnalysis?
    @State private var ply = 0
    @State private var exploration: Game?
    @State private var isFlipped = false
    @State private var isReportPresented = false
    @State private var isPlayersPresented = false

    private static let infoHeight: CGFloat = 58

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
        let date = game.date.formatted(.dateTime.day().month().year().hour().minute())
        return [game.isImported ? "Imported" : nil, date, game.timeControl?.label].compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        ZStack {
            if let replay {
                content(replay)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.secondarySystemBackground))
        .navigationTitle(game.title)
        .navigationSubtitle(players.isEmpty ? subtitle : resultCaption)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .background(SwipeBackDisabler())
        .toolbar {
            if isEditable || !players.isEmpty {
                ToolbarItem(placement: .principal) {
                    if isEditable {
                        Button {
                            isPlayersPresented = true
                        } label: {
                            titleView
                        }
                        .buttonStyle(.plain)
                    } else {
                        titleView
                    }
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
                GameReportView(review: review, players: players, winner: game.result.winner) { target in
                    exploration = nil
                    ply = target
                }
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
    private var titleView: some View {
        if players.isEmpty {
            Text(game.title)
                .font(.headline)
        } else {
            playersHeader
        }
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
                        infoPanel(current, classification: classification, engineLine: engineLine, state: state)
                            .padding(.vertical, 12)
                        VStack(spacing: 12) {
                            clocks(sideToMove: state.sideToMove)
                            backToGameSpace
                            controls(line, classifications: classifications)
                        }
                        .padding([.horizontal, .bottom])
                    }
                }
            } else {
                VStack(spacing: 0) {
                    if isFinished {
                        EvalBar(score: engineLine?.score, state: state)
                    }
                    infoPanel(current, classification: classification, engineLine: engineLine, state: state)
                        .padding(.vertical, 12)
                    board
                    VStack(spacing: 12) {
                        clocks(sideToMove: state.sideToMove)
                        backToGameSpace
                        controls(line, classifications: classifications)
                    }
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

    private func classifications(in line: Game) -> [MoveClassification?] {
        let reviewed = exploration == nil ? line.plies.count : branch ?? 0
        var classifications = line.plies.indices.map { $0 < reviewed ? review?.moves[$0].classification : nil }
        guard let analysis else { return classifications }
        for index in reviewed ..< line.plies.count {
            let played = line.plies[index]
            let before = index == 0 ? line.start : line.plies[index - 1].state
            guard let beforeLine = analysis.line(at: before) else { continue }
            let after = analysis.line(at: played.state)
            guard after.map({ $0.depth >= 12 }) ?? played.state.legalMoves.isEmpty else { continue }
            let previous = index > 0 ? classifications[index - 1] : nil
            classifications[index] = MoveClassifier.classify(played, before: beforeLine, after: after, previous: previous).classification
        }
        return classifications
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

    @ViewBuilder
    private func infoPanel(_ current: Game.Ply?, classification: MoveClassification?, engineLine: EngineLine?, state: GameState) -> some View {
        if let reviewer {
            EvaluationGraph(points: reviewer.evaluations, count: reviewer.total, cornerRadius: 18)
                .frame(height: Self.infoHeight + 24)
                .overlay(alignment: .topLeading) {
                    Text("Reviewing game")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.thinMaterial, in: .capsule)
                        .padding(10)
                }
                .padding(.horizontal)
        } else if analysis != nil {
            let pages = review == nil ? [InfoPage.move] : InfoPage.allCases
            let selection = pages.contains(selectedPage) ? selectedPage : .move
            VStack(spacing: 8) {
                TabView(selection: Binding { selection } set: { selectedPage = $0 }) {
                    ForEach(pages, id: \.self) { page in
                        infoPage(page, current: current, classification: classification, engineLine: engineLine, state: state)
                            .padding(.horizontal)
                            .tag(page)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: Self.infoHeight + 24)
                if pages.count > 1 {
                    PageIndicatorView(count: pages.count, selectedIndex: pages.firstIndex(of: selection) ?? 0)
                }
            }
        }
    }

    @ViewBuilder
    private func infoPage(_ page: InfoPage, current: Game.Ply?, classification: MoveClassification?, engineLine: EngineLine?, state: GameState) -> some View {
        switch page {
        case .move:
            infoCard(cardTitle(current, classification: classification), badge: classification) {
                EngineLineView(line: engineLine, state: state)
            }
        case .graph:
            if let review {
                EvaluationGraph(
                    points: review.evaluations,
                    count: review.evaluations.count,
                    classifications: review.moves.map(\.classification),
                    marker: gamePly,
                    cornerRadius: 18
                ) { target in
                    exploration = nil
                    ply = target
                }
                .frame(height: Self.infoHeight + 24)
            }
        case .summary:
            if let review {
                infoCard(review.opening ?? "Unknown opening", badge: review.opening == nil ? nil : .book) {
                    HStack(spacing: 16) {
                        accuracy(of: .white, in: review)
                        accuracy(of: .black, in: review)
                        Spacer(minLength: 0)
                        Text("Accuracy")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
    }

    private func accuracy(of side: PieceColor, in review: GameReview) -> some View {
        HStack(spacing: 6) {
            Image(Piece(color: side, kind: .king).assetName)
                .resizable()
                .frame(width: 22, height: 22)
            Text(review.accuracy(of: side).map { $0.formatted(GameReview.accuracyFormat) } ?? "")
                .font(.title3.weight(.semibold))
                .fontDesign(.rounded)
                .monospacedDigit()
        }
    }

    private func infoCard(_ title: String, badge: MoveClassification? = nil, @ViewBuilder detail: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if let badge {
                    MoveClassificationBadge(classification: badge)
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .frame(minHeight: 22)
            detail()
                .frame(minHeight: 28)
        }
        .frame(minHeight: Self.infoHeight)
        .padding(.vertical, 12)
        .card()
    }

    private func cardTitle(_ current: Game.Ply?, classification: MoveClassification?) -> String {
        guard let current else { return "Starting position" }
        return classification.map { "\(current.san) \($0.phrase)" } ?? current.san
    }

    @ViewBuilder
    private func clocks(sideToMove: PieceColor) -> some View {
        if players.isEmpty {
            ViewThatFits(in: .horizontal) {
                clocks(sideToMove: sideToMove, showsNames: true)
                clocks(sideToMove: sideToMove, showsNames: false)
            }
        } else {
            HStack(spacing: 12) {
                playerClock(.white, isActive: sideToMove == .white)
                playerClock(.black, isActive: sideToMove == .black)
            }
        }
    }

    private func clocks(sideToMove: PieceColor, showsNames: Bool) -> some View {
        HStack(spacing: 12) {
            clock(.white, isActive: sideToMove == .white, showsName: showsNames)
            clock(.black, isActive: sideToMove == .black, showsName: showsNames)
        }
    }

    private func clock(_ side: PieceColor, isActive: Bool, showsName: Bool) -> some View {
        let remaining = remaining(for: side)
        return HStack(spacing: 8) {
            Image(Piece(color: side, kind: .king).assetName)
                .resizable()
                .frame(width: 28, height: 28)
            if showsName {
                Text(side.name)
                    .font(.subheadline.weight(.semibold))
            }
            if let remaining {
                clockText(remaining)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(isActive ? HierarchicalShapeStyle.primary : .secondary)
        .card(isHighlighted: isActive)
    }

    private func playerClock(_ side: PieceColor, isActive: Bool) -> some View {
        HStack(spacing: 10) {
            PlayerAvatar(player: players[side], size: 28, side: side, isWinner: side == game.result.winner)
            VStack(alignment: .leading, spacing: 0) {
                Text(players.name(of: side))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if let remaining = remaining(for: side) {
                    clockText(remaining)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
        .foregroundStyle(isActive ? HierarchicalShapeStyle.primary : .secondary)
        .card(isHighlighted: isActive)
    }

    private func clockText(_ remaining: Duration) -> some View {
        Text(remaining.clockText)
            .font(.title3.weight(.semibold))
            .fontDesign(.rounded)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    private func remaining(for side: PieceColor) -> Duration? {
        let clocks = game.clocks
        let index = clocks.indices.prefix(gamePly).last { $0.isMultiple(of: 2) == (side == .white) }
        return index.map { clocks[$0] } ?? game.timeControl?.base
    }

    private var backToGameSpace: some View {
        Color.clear
            .overlay {
                if exploration != nil {
                    Button {
                        ply = gamePly
                        exploration = nil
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

    private func controls(_ line: Game, classifications: [MoveClassification?]) -> some View {
        let last = line.plies.count
        return HStack(spacing: 6) {
            step("Previous move", systemImage: "chevron.backward", to: ply - 1, onHold: 0, last: last)
            moveStrip(line, classifications: classifications)
            step("Next move", systemImage: "chevron.forward", to: ply + 1, onHold: last, last: last)
        }
    }

    private func moveStrip(_ line: Game, classifications: [MoveClassification?]) -> some View {
        let reviewed = exploration == nil ? line.plies.count : branch ?? 0
        return ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 2) {
                    ForEach(line.plies.indices, id: \.self) { index in
                        moveChip(
                            line.plies[index],
                            index: index,
                            classification: classifications[index],
                            isExplored: index >= reviewed
                        )
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            .mask {
                HStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 16)
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 16)
                }
            }
            .onChange(of: ply, initial: true) { _, _ in
                scrollToCurrentMove(proxy)
            }
            .onChange(of: review == nil) { _, _ in
                scrollToCurrentMove(proxy)
            }
            .onChange(of: line.plies.count) { _, _ in
                scrollToCurrentMove(proxy)
            }
        }
    }

    private func scrollToCurrentMove(_ proxy: ScrollViewProxy) {
        withAnimation(.snappy) {
            proxy.scrollTo(max(ply, 1), anchor: ply == 0 ? .leading : .center)
        }
    }

    private func moveChip(_ move: Game.Ply, index: Int, classification: MoveClassification?, isExplored: Bool) -> some View {
        let isCurrent = index + 1 == ply
        let number = index.isMultiple(of: 2) ? "\(index / 2 + 1). " : ""
        return Button {
            ply = index + 1
        } label: {
            HStack(spacing: 4) {
                if let classification, classification.isNotable {
                    MoveClassificationBadge(classification: classification, size: 16)
                }
                Text(number + move.san)
                    .font(.subheadline.weight(isCurrent ? .bold : .medium))
                    .monospacedDigit()
            }
            .foregroundStyle(isExplored ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(isCurrent ? Color.accentColor.opacity(0.15) : .clear, in: .rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .id(index + 1)
    }

    private func step(_ title: String, systemImage: String, to target: Int, onHold end: Int, last: Int) -> some View {
        Button {
            ply = target
        } label: {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .fontWeight(.semibold)
                .frame(width: 18, height: 18)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .simultaneousGesture(LongPressGesture().onEnded { _ in ply = end })
        .disabled(!(0...last).contains(target) || target == ply)
    }
}

private extension View {
    func card(isHighlighted: Bool = false) -> some View {
        padding(.horizontal, 14)
            .frame(minHeight: 52)
            .background(Color(.tertiarySystemBackground), in: .rect(cornerRadius: 18))
            .overlay {
                if isHighlighted {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(.tint, lineWidth: 2)
                }
            }
    }
}

private struct SwipeBackDisabler: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller {
        Controller()
    }

    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController {
        private var recognizers: [UIGestureRecognizer] = []

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            recognizers = [
                navigationController?.interactivePopGestureRecognizer,
                navigationController?.interactiveContentPopGestureRecognizer,
            ].compactMap { $0 }
            for recognizer in recognizers {
                recognizer.isEnabled = false
            }
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            for recognizer in recognizers {
                recognizer.isEnabled = true
            }
        }
    }
}
