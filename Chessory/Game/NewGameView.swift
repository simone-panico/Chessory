import ChessRules
import SwiftData
import SwiftUI

struct NewGameView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @AppStorage(SettingsKey.hasSeenConnectGuide) private var hasSeenConnectGuide = false
    @State private var isShowingTimeControl = false
    @State private var isShowingGuide = false
    let onStart: () -> Void
    let onOpenBoard: () -> Void

    private let maxContentWidth: CGFloat = 560

    private var timeControl: TimeControl {
        recorder.clock.timeControl
    }

    private var isBoardReady: Bool {
        recorder.boardPosition == recorder.game.start.position
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if let id = recorder.lastGameID {
                    LastGameCapsule(id: id)
                }
                MatchupCard()
                VStack(alignment: .leading, spacing: 8) {
                    Text("Time control")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.leading, 4)
                    timeControls
                }
            }
            .padding()
            .frame(maxWidth: maxContentWidth)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                if let errorMessage = session.errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                boardStatus
                    .font(.footnote.weight(.medium))
                startButton
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
            .frame(maxWidth: maxContentWidth)
        }
        .sheet(isPresented: $isShowingGuide) {
            ConnectBoardGuide()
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
            .popover(isPresented: $isShowingTimeControl) {
                TimeControlPicker()
                    .presentationCompactAdaptation(.sheet)
            }
        }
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
                .contentShape(.hoverEffect, .rect(cornerRadius: 10))
                .hoverEffect(.highlight)
        }
        .buttonStyle(.plain)
    }

    private func unlock() {
        if recorder.isOver {
            recorder.reset()
        }
    }

    private var boardStatus: some View {
        HStack(spacing: 8) {
            connectionStatus
            Button("How to connect", systemImage: "questionmark") {
                isShowingGuide = true
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
        }
    }

    @ViewBuilder
    private var connectionStatus: some View {
        if session.isBusy {
            HStack(spacing: 8) {
                ProgressView()
                Text("Connecting…")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .glassEffect()
        } else if recorder.boardPosition != nil {
            Button {
                if session.isConnected {
                    onOpenBoard()
                }
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(isBoardReady ? .green : .orange)
                        .frame(width: 8, height: 8)
                    Text(isBoardReady ? "Board ready" : "Pieces not in start position")
                        .foregroundStyle(isBoardReady ? .green : .orange)
                    if let battery = session.battery {
                        Text("\(battery) %")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .buttonStyle(.glass)
        } else {
            Button("Connect board", systemImage: "dot.radiowaves.left.and.right") {
                if hasSeenConnectGuide {
                    session.connect()
                } else {
                    hasSeenConnectGuide = true
                    isShowingGuide = true
                }
            }
            .buttonStyle(.glass)
        }
    }

    private var startButton: some View {
        Button(action: onStart) {
            Label("Start game", systemImage: "play.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.extraLarge)
    }
}

private struct LastGameCapsule: View {
    @Environment(FriendSharing.self) private var sharing
    @Query private var games: [SavedGame]

    init(id: UUID) {
        _games = Query(filter: #Predicate<SavedGame> { $0.id == id })
    }

    var body: some View {
        if let game = games.first {
            NavigationLink(value: game) {
                HStack(spacing: 8) {
                    icon(game.players)
                    Text(game.title(for: sharing.me))
                        .fontWeight(.semibold)
                        .lineLimit(1)
                    if let timeControl = game.timeControl {
                        Text("· \(timeControl.label)")
                            .foregroundStyle(.secondary)
                    }
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .font(.subheadline)
                .padding(.leading, 6)
                .padding(.trailing, 12)
                .padding(.vertical, 6)
                .background(Color(.tertiarySystemFill), in: .capsule)
                .contentShape(.hoverEffect, .capsule)
                .hoverEffect(.highlight)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func icon(_ players: GamePlayers) -> some View {
        if players.isEmpty {
            Image(systemName: "clock.arrow.circlepath")
                .foregroundStyle(.secondary)
                .frame(width: 24, height: 24)
        } else {
            HStack(spacing: -8) {
                PlayerAvatar(player: players.white, size: 24)
                PlayerAvatar(player: players.black, size: 24)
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
