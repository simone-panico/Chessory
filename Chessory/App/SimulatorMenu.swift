#if targetEnvironment(simulator)
import ChessRules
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

    private static let sampleMoves = [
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
#endif
