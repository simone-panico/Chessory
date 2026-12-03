#if targetEnvironment(simulator)
import ChessRules
import SwiftUI

enum SampleGames {
    static let opera = [
        "e4", "e5", "Nf3", "d6", "d4", "Bg4", "dxe5", "Bxf3", "Qxf3", "dxe5", "Bc4", "Nf6", "Qb3", "Qe7",
        "Nc3", "c6", "Bg5", "b5", "Nxb5", "cxb5", "Bxb5+", "Nbd7", "O-O-O", "Rd8", "Rxd7", "Rxd7", "Rd1", "Qe6",
        "Bxd7+", "Nxd7", "Qb8+", "Nxb8", "Rd8#",
    ]
}

extension Player {
    static let sampleMe = sample("simone-panico", color: .teal)
    static let sampleFriends = [
        sample("Anna", color: .purple),
        sample("Luca", color: .orange),
        sample("massimiliano-bernasconi", color: .indigo),
        Player(id: "sample-Noah", name: "Noah"),
    ]

    private static func sample(_ name: String, color: Color) -> Player {
        let renderer = ImageRenderer(
            content: Text(name.prefix(1))
                .font(.system(size: 56, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 120, height: 120)
                .background(color.gradient)
        )
        return Player(id: "sample-\(name)", name: name, photo: renderer.uiImage?.jpegData(compressionQuality: 0.8))
    }
}

extension LiveSnapshot {
    static let samplePlayerID = Player.sampleFriends[0].id
    private static let sampleGameID = UUID()
    private static let sampleStart = Date.now
    private static let sampleMoveInterval: TimeInterval = 4
    private static let sampleOpening = 6

    static func sample(at date: Date = .now) -> LiveSnapshot {
        let moves = SampleGames.opera
        let elapsed = Int(date.timeIntervalSince(sampleStart) / sampleMoveInterval)
        let played = min(moves.count, sampleOpening + elapsed)
        let game = Game(san: Array(moves.prefix(played)))
        let timeControl = TimeControl(minutes: 3, increment: 2)
        let spentPerMove = Duration.seconds(sampleMoveInterval) - timeControl.increment
        return LiveSnapshot(
            playerID: samplePlayerID,
            playerName: Player.sampleFriends[0].name,
            gameID: sampleGameID,
            moves: game.sanMoves,
            players: GamePlayers(white: Player.sampleFriends[0], black: Player.sampleFriends[1]),
            timeControl: timeControl,
            white: timeControl.base - spentPerMove * ((played + 1) / 2),
            black: timeControl.base - spentPerMove * (played / 2),
            running: game.result == .ongoing ? game.state.sideToMove : nil,
            result: game.result,
            updatedAt: sampleStart + Double(played - sampleOpening) * sampleMoveInterval
        )
    }
}
#endif
