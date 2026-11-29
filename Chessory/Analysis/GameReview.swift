import ChessnutProtocol
import ChessRules
import Foundation

nonisolated struct GameReview: Codable {
    nonisolated struct Move: Codable {
        let classification: MoveClassification
        let accuracy: Double

        init(classification: MoveClassification, loss: Double) {
            self.classification = classification
            accuracy = min(100, max(0, 103.1668 * exp(-4.354 * loss) - 3.1669))
        }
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
        Self.accuracy(of: side, in: moves)
    }

    static func accuracy(of side: PieceColor, in moves: [Move?]) -> Double? {
        let accuracies = stride(from: side == .white ? 0 : 1, to: moves.count, by: 2).compactMap { moves[$0]?.accuracy }
        guard !accuracies.isEmpty else { return nil }
        return accuracies.reduce(0, +) / Double(accuracies.count)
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
