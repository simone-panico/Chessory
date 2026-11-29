#if targetEnvironment(simulator)
import ChessRules
import ChessnutProtocol
import SwiftUI

struct SimulatorMenu: View {
    @Environment(GameRecorder.self) private var recorder

    var body: some View {
        Menu("Simulate", systemImage: "wand.and.stars") {
            Button("Play random move", systemImage: "die.face.5") {
                let state = recorder.game.state
                guard let move = state.legalMoves.randomElement() else { return }
                recorder.observe(state.applying(move).position)
            }
            .disabled(recorder.isOver)
            Button("Slide random move", systemImage: "hand.draw") {
                slideRandomMove()
            }
            .disabled(recorder.isOver)
            Button("Correct last move", systemImage: "arrow.triangle.2.circlepath") {
                correctLastMove()
            }
            .disabled(recorder.game.plies.isEmpty || recorder.isOver)
            Button("Play sample game", systemImage: "text.book.closed") {
                for ply in Game(san: Self.sampleMoves).plies {
                    recorder.observe(ply.state.position)
                }
            }
            .disabled(!recorder.game.plies.isEmpty || recorder.isOver)
            Button("Take back", systemImage: "arrow.uturn.backward") {
                let previous = recorder.game.plies.dropLast().last?.state ?? recorder.game.start
                recorder.observe(previous.position)
            }
            .disabled(recorder.game.plies.isEmpty || recorder.isOver)
            Button("Reset pieces", systemImage: "arrow.counterclockwise") {
                recorder.observe(recorder.game.start.position)
            }
            .disabled(recorder.boardPosition == recorder.game.start.position)
        }
        .task {
            if recorder.boardPosition == nil {
                recorder.observe(recorder.game.start.position)
            }
        }
    }

    private func slideRandomMove() {
        let state = recorder.game.state
        let slides = state.legalMoves.map { move in (move, path(of: move, in: state.legalMoves)) }
            .filter { !$0.1.isEmpty }
        guard let (move, path) = slides.randomElement() else { return }
        Task {
            for step in path + [move] {
                recorder.observe(state.applying(step).position)
                try? await Task.sleep(for: .milliseconds(120))
            }
        }
    }

    private func correctLastMove() {
        let game = recorder.game
        let previous = game.plies.dropLast().last?.state ?? game.start
        guard let last = game.plies.last,
            let move = previous.legalMoves.filter({ $0 != last.move }).randomElement()
        else { return }
        recorder.observe(previous.applying(move).position)
    }

    private func path(of move: Move, in moves: [Move]) -> [Move] {
        let files = move.to.file.rawValue - move.from.file.rawValue
        let ranks = move.to.rank.rawValue - move.from.rank.rawValue
        let steps = max(abs(files), abs(ranks))
        guard steps > 1, files == 0 || ranks == 0 || abs(files) == abs(ranks) else { return [] }
        let path = (1..<steps).compactMap { step in
            moves.first {
                $0.from == move.from && $0.promotion == nil
                    && $0.to.file.rawValue == move.from.file.rawValue + files / steps * step
                    && $0.to.rank.rawValue == move.from.rank.rawValue + ranks / steps * step
            }
        }
        return path.count == steps - 1 ? path : []
    }

    static let sampleMoves = [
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
        let moves = SimulatorMenu.sampleMoves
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
