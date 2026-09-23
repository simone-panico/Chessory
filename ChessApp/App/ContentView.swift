import ChessRules
import ChessnutKit
import SwiftUI

struct ContentView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @State private var isShowingBoardSheet = false
    @State private var isOutOfSync = false

    private var mismatch: Position.Changes? {
        guard let position = session.position, position != recorder.game.state.position else { return nil }
        return position.changes(from: recorder.game.state.position)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let errorMessage = session.errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding()
                }
                if isOutOfSync {
                    Label("Board differs from the recorded position", systemImage: "exclamationmark.triangle")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.orange)
                        .padding(.vertical, 8)
                }
                GameView()
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ConnectionButton {
                        isShowingBoardSheet = true
                    }
                }
            }
            .sheet(isPresented: $isShowingBoardSheet) {
                BoardSheet()
            }
            .onChange(of: session.isConnected) { _, isConnected in
                if !isConnected {
                    isShowingBoardSheet = false
                }
            }
        }
        .onChange(of: session.position) { _, position in
            if let position {
                recorder.observe(position)
            }
        }
        .task(id: mismatch) {
            guard let mismatch else {
                if isOutOfSync {
                    isOutOfSync = false
                    await session.highlight(.none)
                }
                return
            }
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            isOutOfSync = true
            await session.highlight(LEDMask(mismatch.lifted + mismatch.placed))
        }
    }
}

#Preview {
    ContentView()
        .environment(BoardSession())
        .environment(GameRecorder())
}
