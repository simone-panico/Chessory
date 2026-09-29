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
        guard !recorder.isOver, let position = session.position, position != recorder.game.state.position else { return nil }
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
                    if recorder.isOver {
                        resultCard
                    }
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
                            if !recorder.isOver {
                                Button("End game", systemImage: "flag.checkered", role: .destructive) {
                                    isConfirmingEnd = true
                                }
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
                if recorder.sanMoves.isEmpty {
                    Button("End game", role: .destructive) {
                        recorder.end(in: modelContext)
                    }
                } else {
                    Button("White resigns") {
                        recorder.resign(.white)
                    }
                    Button("Black resigns") {
                        recorder.resign(.black)
                    }
                    Button("Draw agreed") {
                        recorder.agreeDraw()
                    }
                    Button("Save as unfinished", role: .destructive) {
                        recorder.end(in: modelContext)
                    }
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
            timeControlButton
            newGameButton
        }
        .font(.title3.weight(.semibold))
        .controlSize(.extraLarge)
        .padding(.horizontal, 32)
        .frame(maxHeight: .infinity)
    }

    private var resultCard: some View {
        VStack(spacing: 12) {
            VStack(spacing: 2) {
                Text(recorder.summary ?? "")
                    .font(.title3.weight(.semibold))
                Text(recorder.result.rawValue)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 12) {
                timeControlButton
                newGameButton
            }
            .font(.body.weight(.semibold))
            .controlSize(.large)
            if session.isConnected {
                Text("Or set up the pieces for a new game.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.background.secondary, in: .rect(cornerRadius: 24))
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private var timeControlButton: some View {
        Button {
            if recorder.isOver {
                recorder.reset()
            }
            isShowingTimeControl = true
        } label: {
            Label(recorder.clock.timeControl.label, systemImage: "timer")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
    }

    private var newGameButton: some View {
        Button {
            recorder.reset()
            isShowingClock = true
        } label: {
            Label("New Game", systemImage: "play.fill")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
    }
}

#Preview {
    PlayView()
        .environment(BoardSession())
        .environment(GameRecorder())
        .modelContainer(for: SavedGame.self, inMemory: true)
}
