import ChessnutProtocol
import SwiftData
import SwiftUI

extension View {
    func endGameDialog(isPresented: Binding<Bool>, onEnd: @escaping () -> Void = {}) -> some View {
        modifier(EndGameDialog(isPresented: isPresented, onEnd: onEnd))
    }
}

private struct EndGameDialog: ViewModifier {
    @Environment(GameRecorder.self) private var recorder
    @Environment(\.modelContext) private var modelContext
    @Binding var isPresented: Bool
    let onEnd: () -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog("End this game?", isPresented: $isPresented, titleVisibility: .visible) {
            if recorder.sanMoves.isEmpty {
                Button("End game", role: .destructive, action: end)
            } else {
                Button("\(recorder.players.name(of: .white)) resigns") {
                    recorder.resign(.white)
                }
                Button("\(recorder.players.name(of: .black)) resigns") {
                    recorder.resign(.black)
                }
                Button("Draw agreed") {
                    recorder.agreeDraw()
                }
                Button("Save as unfinished", role: .destructive, action: end)
            }
        } message: {
            Text(recorder.sanMoves.isEmpty ? "The clock times are discarded." : "The game is saved in Games.")
        }
    }

    private func end() {
        recorder.end(in: modelContext)
        onEnd()
    }
}
