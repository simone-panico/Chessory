#if targetEnvironment(simulator)
import ChessRules
import Foundation

enum TVSampleGames {
    static let mine = [
        game(SampleGames.opera, white: .sampleMe, black: Player.sampleFriends[0], hoursAgo: 3, timeControl: TimeControl(minutes: 5, increment: 3)),
        game(immortal, white: Player.sampleFriends[1], black: .sampleMe, hoursAgo: 27, timeControl: TimeControl(minutes: 10, increment: 0)),
        game(scholar, white: .sampleMe, black: Player.sampleFriends[3], hoursAgo: 75, timeControl: TimeControl(minutes: 3, increment: 2)),
    ]

    static let friends = [
        FriendGame(sample: game(evergreen, white: Player.sampleFriends[0], black: Player.sampleFriends[1], hoursAgo: 20, timeControl: TimeControl(minutes: 15, increment: 10)), by: Player.sampleFriends[0].name),
    ]

    private static let immortal = [
        "e4", "e5", "f4", "exf4", "Bc4", "Qh4+", "Kf1", "b5", "Bxb5", "Nf6", "Nf3", "Qh6", "d3", "Nh5",
        "Nh4", "Qg5", "Nf5", "c6", "g4", "Nf6", "Rg1", "cxb5", "h4", "Qg6", "h5", "Qg5", "Qf3", "Ng8",
        "Bxf4", "Qf6", "Nc3", "Bc5", "Nd5", "Qxb2", "Bd6", "Bxg1", "e5", "Qxa1+", "Ke2", "Na6", "Nxg7+", "Kd8",
        "Qf6+", "Nxf6", "Be7#",
    ]

    private static let evergreen = [
        "e4", "e5", "Nf3", "Nc6", "Bc4", "Bc5", "b4", "Bxb4", "c3", "Ba5", "d4", "exd4", "O-O", "d3",
        "Qb3", "Qf6", "e5", "Qg6", "Re1", "Nge7", "Ba3", "b5", "Qxb5", "Rb8", "Qa4", "Bb6", "Nbd2", "Bb7",
        "Ne4", "Qf5", "Bxd3", "Qh5", "Nf6+", "gxf6", "exf6", "Rg8", "Rad1", "Qxf3", "Rxe7+", "Nxe7", "Qxd7+", "Kxd7",
        "Bf5+", "Ke8", "Bd7+", "Kf8", "Bxe7#",
    ]

    private static let scholar = ["e4", "e5", "Bc4", "Nc6", "Qh5", "Nf6", "Qxf7#"]

    private static func game(_ moves: [String], white: Player, black: Player, hoursAgo: Double, timeControl: TimeControl) -> SavedGame {
        let replay = Game(san: moves)
        let game = SavedGame(id: UUID())
        game.moves = replay.sanMoves
        game.result = replay.result
        game.date = .now.addingTimeInterval(-hoursAgo * 3600)
        game.timeControl = timeControl
        game.players = GamePlayers(white: white, black: black)
        var remaining = [timeControl.base, timeControl.base]
        game.clocks = replay.plies.indices.map { index in
            remaining[index % 2] += timeControl.increment - .seconds(3 + index * 7 % 13)
            return remaining[index % 2]
        }
        return game
    }
}

extension FriendGame {
    init(sample game: SavedGame, by playerName: String) {
        self.playerName = playerName
        self.game = game
    }
}
#endif
