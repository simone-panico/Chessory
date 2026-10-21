import ChessnutProtocol
import ChessRules
import GameKit
import UIKit

nonisolated struct Player: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
    var photo: Data?
}

extension Player {
    private static let photoSize = CGSize(width: 120, height: 120)

    init(_ player: GKPlayer) async {
        let image = try? await player.loadPhoto(for: .small)
        self.init(
            id: player.gamePlayerID,
            name: player.displayName,
            photo: image?.preparingThumbnail(of: Self.photoSize)?.jpegData(compressionQuality: 0.8)
        )
    }
}

nonisolated struct GamePlayers: Codable, Hashable, Sendable {
    var white: Player?
    var black: Player?

    var isEmpty: Bool {
        white == nil && black == nil
    }

    subscript(side: PieceColor) -> Player? {
        get { side == .white ? white : black }
        set {
            if side == .white {
                white = newValue
            } else {
                black = newValue
            }
        }
    }

    func name(of side: PieceColor) -> String {
        self[side]?.name ?? side.name
    }
}

extension GameResult {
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
}
