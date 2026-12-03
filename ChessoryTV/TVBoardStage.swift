import ChessnutProtocol
import ChessRules
import StockfishEngine
import SwiftUI

struct TVBoardStage<Sidebar: View>: View {
    let state: GameState
    let lastMove: Move?
    let arrow: Move?
    let badge: MoveClassification?
    let score: Evaluation.Score?
    let isFlipped: Bool
    @ViewBuilder let sidebar: Sidebar

    var body: some View {
        HStack(spacing: 56) {
            HStack(spacing: 20) {
                TVEvalBar(score: score, state: state, isFlipped: isFlipped)
                BoardView(state: state, lastMove: lastMove, arrow: arrow, badge: badge, isFlipped: isFlipped)
                    .equatable()
                    .clipShape(.rect(cornerRadius: 8))
            }
            .layoutPriority(1)
            sidebar
                .frame(minWidth: 600, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}

struct TVEvalBar: View {
    let score: Evaluation.Score?
    let state: GameState
    let isFlipped: Bool
    @State private var lastScore: Evaluation.Score?

    private var advantage: Double {
        switch state.result {
        case .whiteWins: 1
        case .blackWins: -1
        case .draw: 0
        case .ongoing: (score ?? lastScore)?.winChance ?? 0
        }
    }

    private var label: String? {
        state.result == .ongoing ? (score ?? lastScore)?.text : state.result.rawValue
    }

    private var whiteEdge: Alignment {
        isFlipped ? .top : .bottom
    }

    var body: some View {
        GeometryReader { proxy in
            Color.white
                .frame(height: proxy.size.height * (1 + advantage) / 2)
                .frame(maxHeight: .infinity, alignment: whiteEdge)
        }
        .background(Color.evalBlack)
        .overlay(alignment: advantage >= 0 ? whiteEdge : (isFlipped ? .bottom : .top)) {
            if let label {
                Text(label)
                    .font(.system(size: 17, weight: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(advantage >= 0 ? Color.evalBlack : .white)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 3)
            }
        }
        .frame(width: 44)
        .clipShape(.rect(cornerRadius: 8))
        .animation(.easeInOut(duration: 0.3), value: advantage)
        .onChange(of: score, initial: true) { _, score in
            if let score {
                lastScore = score
            }
        }
    }
}

struct TVPlayerRow: View {
    let side: PieceColor
    let players: GamePlayers
    let position: Position
    var isActive = false
    var isRunning = false
    var isWinner = false
    var accuracy: Double?
    var remaining: ((Date) -> Duration)?

    var body: some View {
        HStack(spacing: 20) {
            if let player = players[side] {
                PlayerAvatar(player: player, size: 64, side: side, isWinner: isWinner)
            } else {
                KingIcon(side: side, size: 64)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 16) {
                    Text(players.name(of: side))
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    if let accuracy {
                        Label(accuracy.formatted(GameReview.accuracyFormat), systemImage: "scope")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .fixedSize()
                            .contentTransition(.numericText(value: accuracy))
                            .animation(.snappy, value: accuracy)
                    }
                }
                material
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let remaining {
                TimelineView(.animation(minimumInterval: 0.1, paused: !isRunning)) { context in
                    clock(remaining(context.date))
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .background(.fill.quaternary, in: .rect(cornerRadius: 24))
    }

    private var material: some View {
        let advantage = position.material(of: side) - position.material(of: side.opponent)
        return HStack(spacing: 10) {
            ForEach(position.captured(side.opponent), id: \.piece) { group in
                HStack(spacing: -14) {
                    ForEach(0..<group.count, id: \.self) { _ in
                        Image(group.piece.assetName)
                            .resizable()
                            .frame(width: 28, height: 28)
                    }
                }
            }
            if advantage > 0 {
                Text("+\(advantage)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(height: 30)
    }

    private func clock(_ remaining: Duration) -> some View {
        let isLow = remaining < ChessClock.lowTimeThreshold
        let highlight: Color? = isRunning ? (isLow ? .red : .white) : nil
        return Text(remaining.clockText)
            .font(.system(.title3, design: .rounded, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(highlight == nil ? Color.primary : isLow ? .white : .black)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(highlight.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.fill.tertiary), in: .rect(cornerRadius: 14))
            .overlay {
                if isActive, highlight == nil {
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(.tint, lineWidth: 3)
                }
            }
            .animation(.snappy, value: highlight)
    }
}

struct TVAnalysisCard: View {
    let moves: [String]
    let ply: Int
    let classification: MoveClassification?
    let engineLine: EngineLine?
    let state: GameState
    let evaluations: [Double]
    let classifications: [MoveClassification?]

    private var title: Text {
        guard ply > 0 else { return Text("Starting position") }
        let move = Text(TVMoveStrip.label(of: moves[ply - 1], at: ply)).bold()
        guard let classification else { return move }
        return Text("\(move) \(Text(classification.phrase).foregroundStyle(classification.color))")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 16) {
                if let classification {
                    MoveClassificationBadge(classification: classification, size: 44)
                }
                title
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(height: 48)
            bestLine
            EvaluationGraph(points: evaluations, count: evaluations.count, classifications: classifications, marker: ply, cornerRadius: 16)
                .frame(maxHeight: .infinity)
        }
        .padding(28)
        .background(.fill.quaternary, in: .rect(cornerRadius: 28))
    }

    private var bestLine: some View {
        HStack(spacing: 12) {
            if let engineLine {
                Text(engineLine.plies[0].san)
                    .fontWeight(.bold)
                    .foregroundStyle(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Color.arrow, in: .capsule)
                Text(engineLine.plies.dropFirst().prefix(4).map(\.san).joined(separator: " "))
                    .foregroundStyle(.secondary)
            } else if state.isCheckmate {
                Text("Checkmate")
            } else if state.isStalemate {
                Text("Stalemate")
            } else {
                ProgressView()
                Text("Analyzing")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
        .monospacedDigit()
        .lineLimit(1)
        .frame(height: 44)
    }
}

struct TVMoveStrip: View {
    let moves: [String]
    let classifications: [MoveClassification?]
    @Binding var ply: Int
    @FocusState private var focusedPly: Int?

    private static let fade: CGFloat = 40

    static func label(of san: String, at ply: Int) -> String {
        ply.isMultiple(of: 2) ? "\(ply / 2)… \(san)" : "\((ply + 1) / 2). \(san)"
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 16) {
                    ForEach(0...moves.count, id: \.self) { index in
                        Button {
                            ply = index
                        } label: {
                            chip(index)
                        }
                        .focused($focusedPly, equals: index)
                        .id(index)
                    }
                }
                .padding(.vertical, 20)
                .padding(.horizontal, Self.fade)
            }
            .defaultScrollAnchor(.trailing)
            .mask(edgeFade)
            .padding(.horizontal, -Self.fade)
            .focusSection()
            .defaultFocus($focusedPly, ply, priority: .userInitiated)
            .onChange(of: focusedPly) { _, focused in
                if let focused, focused != ply {
                    ply = focused
                }
            }
            .onChange(of: ply) { _, ply in
                if focusedPly != nil, focusedPly != ply {
                    focusedPly = ply
                }
                withAnimation {
                    proxy.scrollTo(ply, anchor: .center)
                }
            }
        }
    }

    private var edgeFade: some View {
        HStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                .frame(width: Self.fade)
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: Self.fade)
        }
    }

    private func chip(_ index: Int) -> some View {
        let classification = index > 0 && classifications.indices.contains(index - 1) ? classifications[index - 1] : nil
        return HStack(spacing: 10) {
            if let classification, classification.isNotable, classification != .book {
                MoveClassificationBadge(classification: classification, size: 30)
            }
            Text(index == 0 ? "Start" : index.isMultiple(of: 2) ? moves[index - 1] : Self.label(of: moves[index - 1], at: index))
                .fontWeight(index == ply ? .bold : .regular)
                .foregroundStyle(index == ply ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
        }
        .font(.callout)
        .monospacedDigit()
    }
}
