import SwiftUI

struct GameView: View {
    @Environment(GameRecorder.self) private var recorder

    var body: some View {
        Group {
            if recorder.sanMoves.isEmpty {
                ContentUnavailableView(
                    "No moves yet",
                    systemImage: "checkerboard.rectangle",
                    description: Text("Moves played on the board appear here.")
                )
            } else {
                MoveList(moves: recorder.sanMoves, clocks: recorder.clocks, result: recorder.result)
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarLeading) {
                ShareLink(item: recorder.pgn)
                Button("New game", systemImage: "arrow.counterclockwise") {
                    recorder.reset()
                }
            }
        }
        .disabled(recorder.isEmpty)
    }
}

#Preview {
    NavigationStack {
        GameView()
    }
    .environment(GameRecorder())
}
