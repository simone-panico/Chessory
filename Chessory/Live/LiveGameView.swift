import ChessnutProtocol
import ChessRules
import SwiftUI

struct LiveGameView: View {
    @State private var feed: LiveGameFeed
    @State private var analysis = EngineAnalysis()
    @State private var isFlipped = false

    init(snapshot: LiveSnapshot) {
        _feed = State(initialValue: LiveGameFeed(snapshot: snapshot))
    }

    private var title: String {
        if feed.snapshot.isIdle { return feed.snapshot.playerName }
        if feed.isOver { return "Ended" }
        return feed.isStale ? "Offline" : "Live"
    }

    private var subtitle: String {
        let snapshot = feed.snapshot
        guard !snapshot.isIdle else { return "" }
        return ["Move \(snapshot.moveNumber)", snapshot.timeControl?.label].compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        let state = feed.game.state
        content(state)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(title)
            .navigationSubtitle(subtitle)
            .navigationBarTitleDisplayMode(.inline)
            .hidesTabBar()
            .toolbar {
                ToolbarItem(placement: .principal) {
                    header
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Flip board", systemImage: "arrow.up.arrow.down") {
                        isFlipped.toggle()
                    }
                }
            }
            .task {
                await feed.follow()
            }
            .task(id: feed.snapshot.isIdle ? nil : state) {
                try? await Task.sleep(for: .milliseconds(200))
                guard !Task.isCancelled, !feed.snapshot.isIdle else { return }
                await analysis.analyze(state)
            }
    }

    private var header: some View {
        HStack(spacing: 6) {
            if feed.isLive {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .foregroundStyle(.red)
                    .symbolEffect(.variableColor.iterative.reversing)
            }
            Text(title)
                .font(.headline)
        }
    }

    @ViewBuilder
    private func content(_ state: GameState) -> some View {
        if feed.snapshot.isIdle {
            ContentUnavailableView(
                "No live game",
                systemImage: "dot.radiowaves.left.and.right",
                description: Text("\(feed.snapshot.playerName) isn't playing right now. The game appears here as soon as it starts.")
            )
        } else {
            let topSide: PieceColor = isFlipped ? .white : .black
            VStack(spacing: 0) {
                playerBar(topSide, position: state.position)
                EvalBar(score: analysis.line(at: state)?.score, state: state)
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        BoardView(state: state, lastMove: feed.game.plies.last?.move, isFlipped: isFlipped)
                            .equatable()
                    }
                playerBar(topSide.opponent, position: state.position)
                Spacer(minLength: 0)
                status
                    .padding(.bottom, 12)
            }
        }
    }

    private func playerBar(_ side: PieceColor, position: Position) -> some View {
        let snapshot = feed.snapshot
        let isRunning = feed.isLive && snapshot.running == side
        return PlayerBar(
            side: side,
            players: snapshot.players,
            position: position,
            isRunning: isRunning,
            remaining: snapshot.timeControl == nil ? nil : { date in
                snapshot.remaining(for: side, at: isRunning ? date : snapshot.updatedAt)
            }
        )
    }

    @ViewBuilder
    private var status: some View {
        if feed.isOver {
            VStack(spacing: 12) {
                statusLabel(ending, systemImage: "flag.checkered", color: .primary)
                if let game = feed.finishedGame {
                    NavigationLink(value: game) {
                        Label("Open review", systemImage: "chart.bar.doc.horizontal")
                            .fontWeight(.semibold)
                            .frame(height: 22)
                            .padding(.horizontal, 12)
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                }
            }
        } else if feed.isStale {
            statusLabel("Connection lost", systemImage: "wifi.exclamationmark", color: .orange)
        } else {
            statusLabel(feed.snapshot.lastMove ?? "Game started", systemImage: nil, color: .primary)
        }
    }

    private var ending: String {
        let snapshot = feed.snapshot
        let players = snapshot.players
        guard let winner = snapshot.result.winner else {
            guard snapshot.result == .draw else { return "Game ended" }
            return feed.game.result == .draw ? "Stalemate" : "Draw agreed"
        }
        let name = players.name(of: winner)
        if feed.game.result == snapshot.result {
            return "Checkmate, \(name) wins"
        }
        if snapshot.timeControl != nil, snapshot.remaining(for: winner.opponent, at: snapshot.updatedAt) == .zero {
            return "\(name) wins on time"
        }
        return "\(players.name(of: winner.opponent)) resigned, \(name) wins"
    }

    private func statusLabel(_ text: String, systemImage: String?, color: Color) -> some View {
        Group {
            if let systemImage {
                Label(text, systemImage: systemImage)
            } else {
                Text(text)
                    .monospacedDigit()
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect()
    }
}
