import ChessnutProtocol
import ChessRules

nonisolated extension GameResult {
    var winner: PieceColor? {
        switch self {
        case .whiteWins: .white
        case .blackWins: .black
        case .draw, .ongoing: nil
        }
    }

    var score: String {
        switch self {
        case .whiteWins: "1 – 0"
        case .blackWins: "0 – 1"
        case .draw: "½ – ½"
        case .ongoing: "vs"
        }
    }

    func points(for side: PieceColor) -> Double {
        switch self {
        case .whiteWins: side == .white ? 1 : 0
        case .blackWins: side == .black ? 1 : 0
        case .draw, .ongoing: 0.5
        }
    }
}
