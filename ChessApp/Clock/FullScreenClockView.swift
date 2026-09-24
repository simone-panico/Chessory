import ChessRules
import ChessnutProtocol
import SwiftUI

struct FullScreenClockView: View {
    @Environment(GameRecorder.self) private var recorder
    @Environment(\.dismiss) private var dismiss

    private var clock: ChessClock { recorder.clock }

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.1, paused: !clock.isRunning)) { _ in
            VStack(spacing: 2) {
                half(.black)
                    .rotationEffect(.degrees(180))
                half(.white)
            }
        }
        .overlay {
            HStack(spacing: 32) {
                Button("Close", systemImage: "xmark") {
                    dismiss()
                }
                ClockPlayButton()
            }
            .labelStyle(.iconOnly)
            .font(.title2)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .glassEffect()
        }
        .ignoresSafeArea()
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .sensoryFeedback(.impact, trigger: clock.phase)
        .sensoryFeedback(.error, trigger: clock.flagged) { _, flagged in
            flagged != nil
        }
        .onChange(of: clock.phase) { _, phase in
            if case .running = phase {
                ClockSound.click()
            }
        }
    }

    private func half(_ side: PieceColor) -> some View {
        ClockFace(side: side, remaining: clock.remaining(for: side), phase: clock.phase, caption: caption)
            .onTapGesture {
                clock.tap(side)
            }
    }

    private var caption: String? {
        if let loser = clock.flagged {
            return "\(loser.opponent.name) wins on time"
        }
        switch recorder.game.result {
        case .whiteWins: return "Checkmate, White wins"
        case .blackWins: return "Checkmate, Black wins"
        case .draw: return "Draw"
        case .ongoing: return clock.phase == .idle ? "Tap to start" : nil
        }
    }
}

#Preview {
    FullScreenClockView()
        .environment(GameRecorder())
}
