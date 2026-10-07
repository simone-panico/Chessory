import ChessRules
import ChessnutKit
import SwiftUI

struct BoardView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let state: GameState
    let lastMove: Move?
    let arrow: Move?
    let badge: MoveClassification?
    let isFlipped: Bool
    let onMove: ((Move) -> Void)?
    @State private var pieces: [BoardPiece]
    @State private var selection: Square?
    @State private var drag: Drag?
    @State private var promotions: [Move] = []

    private struct Drag {
        let from: Square
        var location: CGPoint
    }

    private struct Spin {
        var angle = 0.0
        var scale = 1.0
        var coordinates = 1.0
    }

    init(state: GameState, lastMove: Move? = nil, arrow: Move? = nil, badge: MoveClassification? = nil, isFlipped: Bool = false, onMove: ((Move) -> Void)? = nil) {
        self.state = state
        self.lastMove = lastMove
        self.arrow = arrow
        self.badge = badge
        self.isFlipped = isFlipped
        self.onMove = onMove
        _pieces = State(initialValue: [BoardPiece](state.position))
    }

    private var checkedKing: Square? {
        state.isInCheck ? state.position.king(of: state.sideToMove) : nil
    }

    private var targets: Set<Square> {
        guard let selection else { return [] }
        return Set(state.legalMoves.filter { $0.from == selection }.map(\.to))
    }

    private var spinTrigger: Bool? {
        reduceMotion ? nil : isFlipped
    }

    @KeyframesBuilder<Spin>
    private static var spin: some Keyframes<Spin> {
        KeyframeTrack(\.angle) {
            MoveKeyframe(-180)
            LinearKeyframe(0, duration: 0.6, timingCurve: .easeInOut)
        }
        KeyframeTrack(\.scale) {
            LinearKeyframe(0.7, duration: 0.2, timingCurve: .easeInOut)
            LinearKeyframe(0.7, duration: 0.2)
            LinearKeyframe(1, duration: 0.2, timingCurve: .easeInOut)
        }
        KeyframeTrack(\.coordinates) {
            MoveKeyframe(0)
            LinearKeyframe(0, duration: 0.45)
            LinearKeyframe(1, duration: 0.15)
        }
    }

    private var isPromoting: Binding<Bool> {
        Binding {
            !promotions.isEmpty
        } set: {
            if !$0 {
                promotions = []
            }
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size.width / 8
            ZStack {
                ForEach(Square.allCases, id: \.self) { square in
                    squareView(square, size: size)
                        .position(center(of: square, size: size))
                }
                ForEach(pieces) { piece in
                    let dragLocation = piece.square == drag?.from ? drag?.location : nil
                    Image(piece.piece.assetName)
                        .resizable()
                        .frame(width: size, height: size)
                        .keyframeAnimator(initialValue: Spin(), trigger: spinTrigger) { piece, spin in
                            piece.rotationEffect(.degrees(-spin.angle))
                        } keyframes: { _ in
                            Self.spin
                        }
                        .position(dragLocation ?? center(of: piece.square, size: size))
                        .zIndex(dragLocation == nil ? 0 : 1)
                        .transition(.opacity)
                }
                if let arrow {
                    BoardArrow(points: arrowPoints(for: arrow, size: size), width: size * 0.24)
                        .fill(Color.arrow)
                }
                if let badge, let lastMove {
                    MoveClassificationBadge(classification: badge, size: size * 0.5)
                        .overlay {
                            Circle()
                                .strokeBorder(.white, lineWidth: size * 0.03)
                        }
                        .keyframeAnimator(initialValue: Spin(), trigger: spinTrigger) { badge, spin in
                            badge.rotationEffect(.degrees(-spin.angle))
                        } keyframes: { _ in
                            Self.spin
                        }
                        .position(badgePosition(for: lastMove.to, size: size))
                }
                ForEach(Array(targets), id: \.self) { square in
                    hint(on: square, size: size)
                        .position(center(of: square, size: size))
                }
                ZStack {
                    ForEach(Square.allCases, id: \.self) { square in
                        coordinates(of: square, size: size)
                            .position(center(of: square, size: size))
                    }
                }
                .keyframeAnimator(initialValue: Spin(), trigger: spinTrigger) { coordinates, spin in
                    coordinates.opacity(spin.coordinates)
                } keyframes: { _ in
                    Self.spin
                }
            }
            .keyframeAnimator(initialValue: Spin(), trigger: spinTrigger) { board, spin in
                board
                    .rotationEffect(.degrees(spin.angle))
                    .scaleEffect(spin.scale)
            } keyframes: { _ in
                Self.spin
            }
            .contentShape(.rect)
            .gesture(dragGesture(size: size).exclusively(before: tapGesture(size: size)), isEnabled: onMove != nil)
        }
        .aspectRatio(1, contentMode: .fit)
        .layoutPriority(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Chess board")
        .onChange(of: state.position) { _, position in
            selection = nil
            withAnimation(.snappy(duration: 0.2)) {
                pieces = pieces.moved(to: position)
            }
        }
        .confirmationDialog("Promote to", isPresented: isPromoting, titleVisibility: .visible) {
            ForEach(promotions, id: \.self) { move in
                if let promotion = move.promotion {
                    Button(promotion.name) {
                        onMove?(move)
                    }
                }
            }
        }
    }

    private func tapGesture(size: CGFloat) -> some Gesture {
        SpatialTapGesture().onEnded { value in
            guard let square = square(at: value.location, size: size) else { return }
            let candidates = selection.map { moves(from: $0, to: square) } ?? []
            if candidates.isEmpty {
                selection = square != selection && isMovable(square) ? square : nil
            } else {
                play(candidates)
            }
        }
    }

    private func dragGesture(size: CGFloat) -> some Gesture {
        DragGesture()
            .onChanged { value in
                if drag == nil {
                    guard let from = square(at: value.startLocation, size: size), isMovable(from) else { return }
                    selection = from
                    drag = Drag(from: from, location: value.location)
                } else {
                    drag?.location = value.location
                }
            }
            .onEnded { value in
                guard let from = drag?.from else { return }
                let candidates = square(at: value.location, size: size).map { moves(from: from, to: $0) } ?? []
                if candidates.count == 1 {
                    pieces = pieces.moved(to: state.applying(candidates[0]).position)
                    drag = nil
                } else {
                    withAnimation(.snappy(duration: 0.2)) {
                        drag = nil
                    }
                }
                play(candidates)
            }
    }

    private func play(_ candidates: [Move]) {
        guard !candidates.isEmpty else { return }
        selection = nil
        if candidates.count == 1 {
            onMove?(candidates[0])
        } else {
            promotions = candidates
        }
    }

    private func moves(from: Square, to: Square) -> [Move] {
        state.legalMoves.filter { $0.from == from && $0.to == to }
    }

    private func isMovable(_ square: Square) -> Bool {
        state.position[square]?.color == state.sideToMove
    }

    private func squareView(_ square: Square, size: CGFloat) -> some View {
        Rectangle()
            .fill(square.isLight ? Color.boardLight : .boardDark)
            .overlay {
                if square == selection {
                    Color.lastMove
                } else if square == lastMove?.from || square == lastMove?.to {
                    badge?.color.opacity(0.5) ?? Color.lastMove
                }
            }
            .overlay {
                if square == checkedKing {
                    RadialGradient(colors: [.red, .red.opacity(0)], center: .center, startRadius: 0, endRadius: size * 0.6)
                }
            }
            .frame(width: size, height: size)
    }

    @ViewBuilder
    private func hint(on square: Square, size: CGFloat) -> some View {
        if state.position[square] == nil {
            Circle()
                .fill(Color.hint)
                .frame(width: size * 0.3, height: size * 0.3)
        } else {
            Circle()
                .strokeBorder(Color.hint, lineWidth: size * 0.08)
                .frame(width: size, height: size)
        }
    }

    private func coordinates(of square: Square, size: CGFloat) -> some View {
        let (column, row) = cell(of: square)
        return Color.clear
            .overlay(alignment: .topLeading) {
                if column == 0 {
                    coordinate("\(square.rank)", on: square, size: size)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if row == 7 {
                    coordinate("\(square.file)", on: square, size: size)
                }
            }
            .frame(width: size, height: size)
    }

    private func coordinate(_ text: String, on square: Square, size: CGFloat) -> some View {
        Text(text)
            .font(.system(size: size * 0.22, weight: .semibold))
            .foregroundStyle(square.isLight ? Color.boardDark : .boardLight)
            .padding(size * 0.06)
    }

    private func cell(of square: Square) -> (column: Int, row: Int) {
        let column = square.file.rawValue
        let row = square.rawValue / 8
        return isFlipped ? (7 - column, 7 - row) : (column, row)
    }

    private func arrowPoints(for move: Move, size: CGFloat) -> [CGPoint] {
        let from = center(of: move.from, size: size)
        let to = center(of: move.to, size: size)
        switch (abs(move.to.file.rawValue - move.from.file.rawValue), abs(move.to.rank.rawValue - move.from.rank.rawValue)) {
        case (2, 1): return [from, CGPoint(x: to.x, y: from.y), to]
        case (1, 2): return [from, CGPoint(x: from.x, y: to.y), to]
        default: return [from, to]
        }
    }

    private func badgePosition(for square: Square, size: CGFloat) -> CGPoint {
        let center = center(of: square, size: size)
        let radius = size * 0.25
        return CGPoint(x: min(center.x + size / 2, size * 8 - radius), y: max(center.y - size / 2, radius))
    }

    private func center(of square: Square, size: CGFloat) -> CGPoint {
        let (column, row) = cell(of: square)
        return CGPoint(x: (CGFloat(column) + 0.5) * size, y: (CGFloat(row) + 0.5) * size)
    }

    private func square(at point: CGPoint, size: CGFloat) -> Square? {
        let column = Int((point.x / size).rounded(.down))
        let row = Int((point.y / size).rounded(.down))
        guard (0..<8).contains(column), (0..<8).contains(row) else { return nil }
        return Square(rawValue: isFlipped ? (7 - row) * 8 + 7 - column : row * 8 + column)
    }
}

extension BoardView: Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.state == rhs.state && lhs.lastMove == rhs.lastMove && lhs.arrow == rhs.arrow
            && lhs.badge == rhs.badge && lhs.isFlipped == rhs.isFlipped
    }
}

private extension Square {
    var isLight: Bool {
        (file.rawValue + rank.rawValue).isMultiple(of: 2)
    }
}

private extension PieceKind {
    var name: LocalizedStringKey {
        switch self {
        case .pawn: "Pawn"
        case .knight: "Knight"
        case .bishop: "Bishop"
        case .rook: "Rook"
        case .queen: "Queen"
        case .king: "King"
        }
    }
}

private extension Color {
    static let boardLight = Color(red: 238 / 255, green: 238 / 255, blue: 210 / 255)
    static let boardDark = Color(red: 118 / 255, green: 150 / 255, blue: 86 / 255)
    static let lastMove = Color(red: 1, green: 1, blue: 0.2).opacity(0.5)
    static let hint = Color.black.opacity(0.15)
}

#Preview {
    @Previewable @State var game = Game(san: ["e4", "f6", "Qh5+"])
    BoardView(state: game.state, lastMove: game.plies.last?.move) {
        game.play($0)
    }
}
