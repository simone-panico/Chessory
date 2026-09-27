import ChessRules
import ChessnutKit
import SwiftUI

struct BoardView: View {
    let state: GameState
    let lastMove: Move?
    let isFlipped: Bool
    @State private var pieces: [BoardPiece]

    init(state: GameState, lastMove: Move? = nil, isFlipped: Bool = false) {
        self.state = state
        self.lastMove = lastMove
        self.isFlipped = isFlipped
        _pieces = State(initialValue: [BoardPiece](state.position))
    }

    private var checkedKing: Square? {
        state.isInCheck ? state.position.king(of: state.sideToMove) : nil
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
                    Image(piece.piece.assetName)
                        .resizable()
                        .frame(width: size, height: size)
                        .position(center(of: piece.square, size: size))
                        .transition(.opacity)
                }
                ForEach(Square.allCases, id: \.self) { square in
                    coordinates(of: square, size: size)
                        .position(center(of: square, size: size))
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .layoutPriority(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Chess board")
        .onChange(of: state.position) { _, position in
            withAnimation(.snappy(duration: 0.2)) {
                pieces = pieces.moved(to: position)
            }
        }
    }

    private func squareView(_ square: Square, size: CGFloat) -> some View {
        Rectangle()
            .fill(square.isLight ? Color.boardLight : .boardDark)
            .overlay {
                if square == lastMove?.from || square == lastMove?.to {
                    Color.lastMove
                }
            }
            .overlay {
                if square == checkedKing {
                    RadialGradient(colors: [.red, .red.opacity(0)], center: .center, startRadius: 0, endRadius: size * 0.6)
                }
            }
            .frame(width: size, height: size)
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

    private func center(of square: Square, size: CGFloat) -> CGPoint {
        let (column, row) = cell(of: square)
        return CGPoint(x: (CGFloat(column) + 0.5) * size, y: (CGFloat(row) + 0.5) * size)
    }
}

private extension Square {
    var isLight: Bool {
        (file.rawValue + rank.rawValue).isMultiple(of: 2)
    }
}

private extension Color {
    static let boardLight = Color(red: 238 / 255, green: 238 / 255, blue: 210 / 255)
    static let boardDark = Color(red: 118 / 255, green: 150 / 255, blue: 86 / 255)
    static let lastMove = Color(red: 1, green: 1, blue: 0.2).opacity(0.5)
}

#Preview {
    let game = Game(san: ["e4", "f6", "Qh5+"])
    BoardView(state: game.state, lastMove: game.plies.last?.move)
}
