import ChessRules
import ChessnutKit
import SwiftData
import SwiftUI

struct PlayView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @Environment(\.modelContext) private var modelContext
    @State private var isShowingBoardSheet = false
    @State private var isShowingTimeControl = false
    @State private var isShowingClock = false
    @State private var isConfirmingEnd = false
    @State private var isOutOfSync = false
    @AppStorage("isBoardFlipped") private var isBoardFlipped = false
    @AppStorage("playPane") private var pane = GamePane.board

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
                if recorder.isEmpty {
                    startScreen
                } else {
                    GamePanePicker(selection: $pane)
                    switch pane {
                    case .board:
                        BoardView(
                            state: recorder.game.state,
                            lastMove: recorder.game.plies.last?.move,
                            isFlipped: isBoardFlipped
                        )
                        .frame(maxHeight: .infinity)
                    case .moves:
                        if recorder.sanMoves.isEmpty {
                            Text("Moves played on the board appear here.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxHeight: .infinity)
                        } else {
                            MoveList(moves: recorder.sanMoves, clocks: recorder.clocks, result: recorder.result)
                        }
                    }
                }
            }
            .navigationTitle(recorder.isEmpty ? "Chess" : recorder.clock.timeControl.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !recorder.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu("More", systemImage: "ellipsis") {
                            ShareLink("Share PGN", item: recorder.pgn)
                            Button("Flip board", systemImage: "arrow.up.arrow.down") {
                                isBoardFlipped.toggle()
                            }
                            Button("End game", systemImage: "flag.checkered", role: .destructive) {
                                isConfirmingEnd = true
                            }
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    ConnectionButton {
                        isShowingBoardSheet = true
                    }
                }
                #if targetEnvironment(simulator)
                ToolbarItem(placement: .topBarTrailing) {
                    SimulatorMenu()
                }
                #endif
                if !recorder.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Clock", systemImage: "timer") {
                            isShowingClock = true
                        }
                        .buttonStyle(.glassProminent)
                    }
                }
            }
            .sheet(isPresented: $isShowingBoardSheet) {
                BoardSheet()
            }
            .sheet(isPresented: $isShowingTimeControl) {
                TimeControlPicker()
            }
            .fullScreenCover(isPresented: $isShowingClock) {
                FullScreenClockView()
            }
            .confirmationDialog("End this game?", isPresented: $isConfirmingEnd, titleVisibility: .visible) {
                Button("End game", role: .destructive) {
                    recorder.end(in: modelContext)
                }
            } message: {
                Text(recorder.sanMoves.isEmpty ? "The clock times are discarded." : "The game is saved in Games.")
            }
            .onChange(of: session.isConnected) { _, isConnected in
                if !isConnected {
                    isShowingBoardSheet = false
                }
            }
        }
        .task(id: mismatch) {
            guard let mismatch else {
                isOutOfSync = false
                await session.highlight(.none)
                return
            }
            await session.highlight(LEDMask(mismatch.lifted + mismatch.placed))
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            isOutOfSync = true
        }
    }

    private var startScreen: some View {
        VStack(spacing: 16) {
            Button {
                isShowingTimeControl = true
            } label: {
                Label(recorder.clock.timeControl.label, systemImage: "timer")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            Button {
                recorder.reset()
                isShowingClock = true
            } label: {
                Label("New Game", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
        }
        .font(.title3.weight(.semibold))
        .controlSize(.extraLarge)
        .padding(.horizontal, 32)
        .frame(maxHeight: .infinity)
    }
}

#Preview {
    PlayView()
        .environment(BoardSession())
        .environment(GameRecorder())
        .modelContainer(for: SavedGame.self, inMemory: true)
}
