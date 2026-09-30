import ChessnutProtocol
import SwiftUI

struct FullScreenClockView: View {
    @Environment(GameRecorder.self) private var recorder
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isConfirmingEnd = false

    private var clock: ChessClock { recorder.clock }

    private var canEndGame: Bool {
        if case .paused = clock.phase { !recorder.isOver } else { false }
    }

    var body: some View {
        GeometryReader { geometry in
            let availableHeight = max(0, geometry.size.height - 40)
            let blackHeight = availableHeight * blackShare

            ZStack(alignment: .top) {
                TimelineView(.animation(minimumInterval: 0.1, paused: !clock.isRunning)) { _ in
                    VStack(spacing: 16) {
                        half(.black)
                            .frame(height: blackHeight)
                        half(.white)
                            .frame(height: availableHeight - blackHeight)
                    }
                    .padding(12)
                }
                controls
                    .position(x: geometry.size.width / 2, y: blackHeight + 20)
            }
            .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.86), value: clock.phase)
        }
        .background {
            LinearGradient(
                colors: [Color.accentColor.opacity(0.16), Color(.systemBackground), Color.accentColor.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .background(Color(.systemBackground))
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

    private var blackShare: CGFloat {
        guard !reduceMotion else { return 0.5 }
        switch clock.phase {
        case .running(.black): return 0.57
        case .running(.white): return 0.43
        default: return 0.5
        }
    }

    private var controls: some View {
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
        .glassEffect(.regular.interactive())
    }

    private func half(_ side: PieceColor) -> some View {
        ClockFace(side: side, remaining: clock.remaining(for: side), phase: clock.phase, caption: caption, isFlipped: side == .black)
            .onTapGesture {
                recorder.tap(side)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("\(side.name), \(clock.remaining(for: side).clockText)")
            .accessibilityAction {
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
