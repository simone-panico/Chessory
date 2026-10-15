import ChessnutProtocol
import ChessRules
import Foundation

nonisolated struct GameReview: Codable {
    nonisolated struct Move: Codable {
        let classification: MoveClassification
        let accuracy: Double
    }

    static let currentVersion = 2

    let version: Int
    let moves: [Move]
    let evaluations: [Double]
    let opening: String?

    init(moves: [Move], evaluations: [Double], opening: String?) {
        version = Self.currentVersion
        self.moves = moves
        self.evaluations = evaluations
        self.opening = opening
    }

    func played(by side: PieceColor) -> [Move] {
        stride(from: side == .white ? 0 : 1, to: moves.count, by: 2).map { moves[$0] }
    }

    func accuracy(of side: PieceColor) -> Double? {
        let moves = played(by: side)
        guard !moves.isEmpty else { return nil }
        return moves.map(\.accuracy).reduce(0, +) / Double(moves.count)
    }

    func count(of classification: MoveClassification, by side: PieceColor) -> Int {
        played(by: side).count { $0.classification == classification }
    }

    func firstPly(of classification: MoveClassification, by side: PieceColor) -> Int? {
        stride(from: side == .white ? 0 : 1, to: moves.count, by: 2)
            .first { moves[$0].classification == classification }
            .map { $0 + 1 }
    }
}

extension GameReview {
    static let accuracyFormat = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(1))
}
