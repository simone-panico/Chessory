import ChessRules
import SwiftData
import SwiftUI

struct NewGameView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @State private var isShowingTimeControl = false
    let onStart: () -> Void
    let onOpenBoard: () -> Void

    private var timeControl: TimeControl {
        recorder.clock.timeControl
    }

    private var isBoardReady: Bool {
        recorder.boardPosition == recorder.game.start.position
    }

    var body: some View {
        Form {
            if let id = recorder.lastGameID {
                LastGameSection(id: id)
            }
            Section {
                PlayersCard()
            }
            Section("Time control · \(timeControl.category)") {
                timeControls
            }
            Section {
                boardRow
            } footer: {
                if let errorMessage = session.errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            startButton
        }
        .sheet(isPresented: $isShowingTimeControl) {
            TimeControlPicker()
        }
    }

    private var timeControls: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
            ForEach(TimeControl.presets, id: \.self) { preset in
                chip(isSelected: preset == timeControl) {
                    unlock()
                    recorder.clock.timeControl = preset
                } label: {
                    Text(preset.label)
                }
            }
            chip(isSelected: !TimeControl.presets.contains(timeControl)) {
                unlock()
                isShowingTimeControl = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
        }
        .padding(.vertical, 4)
    }

    private func chip(isSelected: Bool, action: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
        Button(action: action) {
            label()
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 40)
                .foregroundStyle(isSelected ? Color.white : .primary)
                .background(isSelected ? Color.accentColor : Color(.tertiarySystemFill), in: .rect(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private func unlock() {
        if recorder.isOver {
            recorder.reset()
        }
    }

    @ViewBuilder
    private var boardRow: some View {
        if session.isBusy {
            HStack(spacing: 12) {
                ProgressView()
                Text("Connecting…")
                    .foregroundStyle(.secondary)
            }
        } else if recorder.boardPosition != nil {
            Button {
                if session.isConnected {
                    onOpenBoard()
                }
            } label: {
                HStack(spacing: 12) {
                    BatteryRing(level: session.battery, size: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Chessnut board")
                        Text(isBoardReady ? "Ready" : "Set up the pieces")
                            .font(.subheadline)
                            .foregroundStyle(isBoardReady ? .green : .orange)
                    }
                }
            }
            .tint(.primary)
        } else {
            Button("Connect board", systemImage: "dot.radiowaves.left.and.right") {
                session.connect()
            }
        }
    }

    private var startButton: some View {
        Button(action: onStart) {
            Label("Start \(timeControl.label)", systemImage: "play.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.extraLarge)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
}

private struct LastGameSection: View {
    @Query private var games: [SavedGame]

    init(id: UUID) {
        _games = Query(filter: #Predicate<SavedGame> { $0.id == id })
    }

    var body: some View {
        if let game = games.first {
            Section("Last game") {
                NavigationLink(value: game) {
                    SavedGameRow(game: game)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        NewGameView(onStart: {}, onOpenBoard: {})
            .navigationTitle("New game")
    }
    .environment(BoardSession())
    .environment(GameRecorder())
    .environment(FriendSharing())
    .modelContainer(for: SavedGame.self, inMemory: true)
}
