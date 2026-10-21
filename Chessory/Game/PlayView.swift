import ChessRules
import ChessnutKit
import SwiftData
import SwiftUI

struct PlayView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @State private var isShowingBoardSheet = false
    @State private var isShowingTimeControl = false
    @State private var isShowingClock = false
    @State private var isConfirmingEnd = false
    @State private var isOutOfSync = false
    @AppStorage("isBoardFlipped") private var isBoardFlipped = false
    @AppStorage("playPane") private var pane = GamePane.board
    @AppStorage("playMode") private var mode = PlayMode.board

    private var mismatch: Position.Changes? {
        guard recorder.mode == .board, !recorder.isOver, let position = recorder.boardPosition,
              position != recorder.game.state.position else { return nil }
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
                    if recorder.mode == .clockOnly {
                        ContentUnavailableView("Clock only", systemImage: "timer", description: Text("Moves are not recorded in this mode."))
                    } else {
                        GamePanePicker(selection: $pane)
                        switch pane {
                        case .board:
                            BoardView(
                                state: recorder.game.state,
                                lastMove: recorder.game.plies.last?.move,
                                isFlipped: isBoardFlipped
                            )
                            .equatable()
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
            }
            .navigationTitle(recorder.isEmpty ? "Chess" : recorder.clock.timeControl.label)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !recorder.isEmpty, recorder.mode == .board || !recorder.isOver {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu("More", systemImage: "ellipsis") {
                            if recorder.mode == .board {
                                ShareLink("Share PGN", item: recorder.pgn)
                                Button("Flip board", systemImage: "arrow.up.arrow.down") {
                                    isBoardFlipped.toggle()
                                }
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
            .endGameDialog(isPresented: $isConfirmingEnd)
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
            Picker("Mode", selection: $mode) {
                ForEach(PlayMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            PlayersCard()
            timeControlButton
            newGameButton
        }
        .onChange(of: mode, initial: true) {
            recorder.mode = mode
        }
        .font(.title3.weight(.semibold))
        .controlSize(.extraLarge)
        .padding(.horizontal, 32)
        .frame(maxHeight: .infinity)
    }

    private var resultCard: some View {
        VStack(spacing: 12) {
            resultAvatars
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
            if recorder.mode == .board, session.isConnected {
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

    @ViewBuilder
    private var resultAvatars: some View {
        let players = recorder.players
        if !players.isEmpty {
            if let winner = recorder.result.winner {
                HStack(alignment: .bottom, spacing: 14) {
                    PlayerAvatar(player: players[winner], size: 56, isWinner: true)
                    PlayerAvatar(player: players[winner.opponent], size: 34)
                        .opacity(0.5)
                }
                .padding(.top, 14)
            } else {
                HStack(spacing: 14) {
                    PlayerAvatar(player: players.white, size: 44)
                    PlayerAvatar(player: players.black, size: 44)
                }
            }
        }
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
            if recorder.isBoardMissing {
                isShowingBoardSheet = true
            } else {
                isShowingClock = true
            }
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
        .environment(FriendSharing())
        .modelContainer(for: SavedGame.self, inMemory: true)
}
