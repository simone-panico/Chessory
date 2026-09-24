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
                Button("New game", systemImage: "arrow.counterclockwise") {
                    recorder.reset()
                }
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
    }

    private func half(_ side: PieceColor) -> some View {
        ClockFace(side: side, remaining: clock.remaining(for: side), phase: clock.phase, digitSize: 120)
            .onTapGesture {
                clock.tap(side)
            }
    }
}

#Preview {
    FullScreenClockView()
        .environment(GameRecorder())
}
