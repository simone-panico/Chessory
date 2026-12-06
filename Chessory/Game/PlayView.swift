import ChessRules
import ChessnutKit
import SwiftData
import SwiftUI

struct PlayView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @State private var isShowingBoardSheet = false
    @State private var isShowingClock = false
    @State private var isConfirmingEnd = false
    @State private var isOutOfSync = false
    @State private var isWide = false
    @AppStorage(SettingsKey.isBoardFlipped) private var isBoardFlipped = false
    @AppStorage(SettingsKey.playPane) private var pane = GamePane.board

    private var isSettingUp: Bool {
        recorder.isEmpty || recorder.isOver
    }

    private var mismatch: Position.Changes? {
        guard !recorder.isOver, let position = recorder.boardPosition,
              position != recorder.game.state.position else { return nil }
        return position.changes(from: recorder.game.state.position)
    }

    var body: some View {
        NavigationStack {
            Group {
                if isSettingUp {
                    NewGameView(onStart: start) {
                        isShowingBoardSheet = true
                    }
                } else {
                    gameScreen
                }
            }
            .navigationTitle("New game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                toolbar
            }
            .navigationDestination(for: SavedGame.self) { game in
                GameDetailView(game: game)
            }
            .sheet(isPresented: $isShowingBoardSheet) {
                BoardSheet()
            }
            .fullScreenCover(isPresented: $isShowingClock, onDismiss: recorder.discardIfUnplayed) {
                FullScreenClockView()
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

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if !isSettingUp {
            ToolbarItem(placement: .topBarLeading) {
                ShareLink("Share PGN", item: recorder.pgn)
            }
            if !isWide {
                ToolbarItem(placement: .principal) {
                    Picker("View", selection: $pane) {
                        ForEach(GamePane.allCases) { pane in
                            Text(pane.title).tag(pane)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 200)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                ConnectionButton {
                    isShowingBoardSheet = true
                }
            }
        }
        #if targetEnvironment(simulator)
        ToolbarItem(placement: .topBarTrailing) {
            SimulatorMenu()
        }
        #endif
    }

    private var gameScreen: some View {
        let topSide: PieceColor = isBoardFlipped ? .white : .black
        return Group {
            if isWide {
                HStack(spacing: 0) {
                    square(board)
                        .layoutPriority(1)
                    VStack(spacing: 0) {
                        playerBar(topSide)
                        moves
                            .frame(maxHeight: .infinity)
                        playerBar(topSide.opponent)
                        controls
                            .padding(.vertical, 12)
                    }
                    .frame(minWidth: WideLayout.sideColumnMinWidth)
                }
            } else {
                VStack(spacing: 0) {
                    playerBar(topSide)
                    square(center)
                    playerBar(topSide.opponent)
                    Spacer(minLength: 0)
                    controls
                        .padding(.bottom, 12)
                }
            }
        }
        .detectsWideLayout($isWide)
    }

    private func square(_ content: some View) -> some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                content
            }
            .overlay(alignment: .bottom) {
                notice
            }
    }

    private func playerBar(_ side: PieceColor) -> some View {
        let clock = recorder.clock
        return PlayerBar(
            side: side,
            players: recorder.players,
            position: recorder.game.state.position,
            isRunning: clock.runningSide == side
        ) { _ in
            clock.remaining(for: side)
        }
    }

    @ViewBuilder
    private var center: some View {
        switch pane {
        case .board:
            board
        case .moves:
            moves
        }
    }

    private var board: some View {
        BoardView(
            state: recorder.game.state,
            lastMove: recorder.game.plies.last?.move,
            isFlipped: isBoardFlipped
        )
        .equatable()
    }

    @ViewBuilder
    private var moves: some View {
        if recorder.sanMoves.isEmpty {
            Text("Moves played on the board appear here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } else {
            MoveList(moves: recorder.sanMoves, clocks: recorder.clocks, result: recorder.result)
                .listStyle(.plain)
        }
    }

    @ViewBuilder
    private var notice: some View {
        if let errorMessage = session.errorMessage {
            noticeLabel(errorMessage, systemImage: "exclamationmark.octagon", color: .red)
        } else if isOutOfSync {
            noticeLabel("Board differs from the recorded position", systemImage: "exclamationmark.triangle", color: .orange)
        }
    }

    private func noticeLabel(_ text: String, systemImage: String, color: Color) -> some View {
        Label(text, systemImage: systemImage)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .glassEffect()
            .padding(12)
    }

    private var controls: some View {
        HStack(spacing: 12) {
            controlButton("Flip board", systemImage: "arrow.up.arrow.down") {
                isBoardFlipped.toggle()
            }
            Button {
                isShowingClock = true
            } label: {
                Label("Clock", systemImage: "timer")
                    .fontWeight(.semibold)
                    .frame(height: 22)
                    .padding(.horizontal, 12)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            controlButton("End game", systemImage: "flag.checkered") {
                isConfirmingEnd = true
            }
            .endGameDialog(isPresented: $isConfirmingEnd)
        }
    }

    private func controlButton(_ title: LocalizedStringKey, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .fontWeight(.semibold)
                .frame(width: 22, height: 22)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.large)
    }

    private func start() {
        if recorder.isBoardMissing {
            recorder.reset()
            session.connect()
        } else {
            recorder.start()
            isShowingClock = true
        }
    }
}

#Preview {
    PlayView()
        .environment(BoardSession())
        .environment(GameRecorder())
        .environment(FriendSharing())
        .modelContainer(for: SavedGame.self, inMemory: true)
}
