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
}
#endif
