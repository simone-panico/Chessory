import ChessnutProtocol
import SwiftUI

struct FullScreenClockView: View {
    @Environment(GameRecorder.self) private var recorder
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingEnd = false

    private var clock: ChessClock { recorder.clock }

    private var canEndGame: Bool {
        if case .paused = clock.phase { !recorder.isOver } else { false }
    }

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
                if canEndGame {
                    Button("End game", systemImage: "flag.checkered") {
                        isConfirmingEnd = true
                    }
                }
            }
            .labelStyle(.iconOnly)
            .font(.title2)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .glassEffect(.clear.interactive())
        }
        .ignoresSafeArea()
        .endGameDialog(isPresented: $isConfirmingEnd) {
            dismiss()
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .sensoryFeedback(.impact, trigger: clock.phase)
        .sensoryFeedback(.error, trigger: clock.flagged) { _, flagged in
            flagged != nil
        }
    }

    private func half(_ side: PieceColor) -> some View {
        ClockFace(side: side, remaining: clock.remaining(for: side), phase: clock.phase, caption: caption)
            .onTapGesture {
                recorder.tap(side)
            }
    }

    private var caption: String? {
        recorder.summary ?? (clock.phase == .idle ? "Tap to start" : nil)
    }
}

#Preview {
    FullScreenClockView()
        .environment(GameRecorder())
}
