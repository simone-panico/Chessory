import ChessRules
import ChessnutProtocol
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

    private var subtitle: String {
        let date = game.date.formatted(.dateTime.day().month().year().hour().minute())
        return game.timeControl.map { "\(date) · \($0.label)" } ?? date
    }

    var body: some View {
        ZStack {
            if let replay {
                content(replay)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(game.title)
        .navigationSubtitle(subtitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .toolbar {
            Button("Flip board", systemImage: "arrow.up.arrow.down") {
                isFlipped.toggle()
            }
            if review != nil {
                Button("Game report", systemImage: "chart.bar.doc.horizontal") {
                    isReportPresented = true
                }
            }
        }
        .sheet(isPresented: $isReportPresented) {
            if let review {
                GameReportView(review: review)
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

    private func content(_ replay: Game) -> some View {
        let line = exploration ?? replay
        let current = ply == 0 ? nil : line.plies[ply - 1]
        let state = current?.state ?? line.start
        let engineLine = analysis?.line(at: state)
        let classification = exploration == nil && ply > 0 ? review?.moves[ply - 1].classification : nil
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
                                EvalBar(score: analysis?.score, state: state)
                            }
                        }
                    VStack(spacing: 12) {
                        infoCard(current, classification: classification, engineLine: engineLine, state: state)
                        clocks(sideToMove: state.sideToMove)
                        Spacer(minLength: 0)
                        controls(line)
                    }
                    .padding()
                }
            } else {
                VStack(spacing: 0) {
                    if isFinished {
                        EvalBar(score: analysis?.score, state: state)
                    }
                    infoCard(current, classification: classification, engineLine: engineLine, state: state)
                        .padding(.horizontal)
                        .padding(.vertical, 12)
                    board
                    VStack(spacing: 12) {
                        clocks(sideToMove: state.sideToMove)
                        Spacer(minLength: 0)
                        controls(line)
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
    private func infoCard(_ current: Game.Ply?, classification: MoveClassification?, engineLine: EngineLine?, state: GameState) -> some View {
        if let reviewer {
            infoCard("Reviewing game") {
                ProgressView(value: Double(reviewer.completed), total: Double(reviewer.total))
            }
        } else if analysis != nil {
            infoCard(cardTitle(current, classification: classification), badge: classification) {
                EngineLineView(line: engineLine, state: state)
            }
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
        .padding(.vertical, 12)
        .card()
    }

    private func cardTitle(_ current: Game.Ply?, classification: MoveClassification?) -> String {
        guard let current else { return "Starting position" }
        return classification.map { "\(current.san) \($0.phrase)" } ?? current.san
    }

    private func clocks(sideToMove: PieceColor) -> some View {
        ViewThatFits(in: .horizontal) {
            clocks(sideToMove: sideToMove, showsNames: true)
            clocks(sideToMove: sideToMove, showsNames: false)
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
                Text(remaining.clockText)
                    .font(.title3.weight(.semibold))
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(isActive ? HierarchicalShapeStyle.primary : .secondary)
        .card(isHighlighted: isActive)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(side.name)
        .accessibilityValue(remaining?.clockText ?? "")
    }

    private func remaining(for side: PieceColor) -> Duration? {
        let clocks = game.clocks
        let index = clocks.indices.prefix(gamePly).last { $0.isMultiple(of: 2) == (side == .white) }
        return index.map { clocks[$0] } ?? game.timeControl?.base
    }

    private func controls(_ line: Game) -> some View {
        let last = line.plies.count
        return HStack(spacing: 6) {
            step("Previous move", systemImage: "chevron.backward", to: ply - 1, last: last)
            moveIndicator(line)
                .frame(maxWidth: .infinity)
            step("Next move", systemImage: "chevron.forward", to: ply + 1, last: last)
        }
        .fontWeight(.semibold)
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.large)
    }

    @ViewBuilder
    private func moveIndicator(_ line: Game) -> some View {
        if exploration == nil {
            Text(moveTitle(line))
                .font(.headline)
                .monospacedDigit()
                .lineLimit(1)
        } else {
            Button {
                ply = gamePly
                exploration = nil
            } label: {
                Label("Back to game", systemImage: "arrow.uturn.backward")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.regular)
        }
    }

    private func moveTitle(_ line: Game) -> String {
        guard ply > 0 else { return "Start" }
        let san = line.plies[ply - 1].san
        let number = (ply + 1) / 2
        return ply.isMultiple(of: 2) ? "\(number)... \(san)" : "\(number). \(san)"
    }

    private func step(_ title: String, systemImage: String, to target: Int, last: Int) -> some View {
        Button {
            ply = target
        } label: {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .frame(width: 18, height: 18)
        }
        .disabled(!(0...last).contains(target) || target == ply)
    }
}

private extension View {
    func card(isHighlighted: Bool = false) -> some View {
        padding(.horizontal, 14)
            .frame(minHeight: 52)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
            .overlay {
                if isHighlighted {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(.tint, lineWidth: 2)
                }
            }
    }
}
