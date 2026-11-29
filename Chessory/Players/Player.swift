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
