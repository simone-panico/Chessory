import ChessRules
import ChessnutProtocol
import SwiftUI

struct FullScreenClockView: View {
    private struct Refusal: Equatable {
        let side: PieceColor?
        let block: GameRecorder.PressBlock
        let id = UUID()
    }

    @Environment(GameRecorder.self) private var recorder
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingEnd = false
    @State private var refusal: Refusal?

    private var clock: ChessClock { recorder.clock }

    private var canSwapColors: Bool {
        recorder.clockSettings.isAutomatic && clock.phase == .idle
    }

    private var canEndGame: Bool {
        if case .paused = clock.phase { !recorder.isOver } else { false }
    }

    var body: some View {
        GeometryReader { geometry in
            let availableHeight = max(0, geometry.size.height - 40)
            let topHeight = availableHeight * topShare

            ZStack(alignment: .top) {
                TimelineView(.animation(minimumInterval: 0.1, paused: !clock.isRunning)) { _ in
                    VStack(spacing: 16) {
                        half(clock.topSide)
                            .frame(height: topHeight)
                        half(clock.topSide.opponent)
                            .frame(height: availableHeight - topHeight)
                    }
                    .padding(12)
                }
                controls
                    .position(x: geometry.size.width / 2, y: topHeight + 20)
            }
            .animation(.spring(response: 0.55, dampingFraction: 0.86), value: clock.phase)
            .animation(.snappy, value: clock.topSide)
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
        .sensoryFeedback(.error, trigger: refusal) { _, refusal in
            refusal != nil
        }
        .task(id: refusal) {
            guard refusal != nil else { return }
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            refusal = nil
        }
    }

    private var topShare: CGFloat {
        switch clock.phase {
        case .running(clock.topSide): return 0.57
        case .running: return 0.43
        default: return 0.5
        }
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button("Close", systemImage: "xmark") {
                dismiss()
            }
            ClockPlayButton { block in
                refusal = Refusal(side: nil, block: block)
            }
            if canSwapColors {
                Button("Swap colors", systemImage: "arrow.up.arrow.down", action: clock.swapSides)
            }
            if canEndGame {
                Button("End game", systemImage: "flag.checkered") {
                    isConfirmingEnd = true
                }
            }
        }
        .labelStyle(ControlLabelStyle())
        .font(.title2)
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .glassEffect(.regular.interactive())
    }

    private func half(_ side: PieceColor) -> some View {
        ClockFace(
            side: side,
            remaining: clock.remaining(for: side),
            phase: clock.phase,
            caption: caption(for: side),
            isFlipped: side == clock.topSide,
            player: clock.phase == .idle ? recorder.players[side] : nil,
            showsColor: canSwapColors
        )
            .onTapGesture {
                press(side)
            }
    }

    private func press(_ side: PieceColor) {
        if let block = recorder.tap(side) {
            refusal = Refusal(side: side, block: block)
        }
    }

    private func caption(for side: PieceColor) -> String? {
        if let refusal, refusal.side == nil || refusal.side == side {
            return refusal.block.hint
        }
        if let summary = recorder.summary {
            return summary
        }
        if clock.phase == .idle {
            return recorder.clockSettings.isAutomatic ? "Starts with White's move" : "Tap to start"
        }
        return recorder.isBoardMissing ? "Board disconnected" : nil
    }
}

private struct ControlLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.icon
            .frame(width: 44, height: 44)
            .contentShape(.rect)
    }
}

#Preview {
    FullScreenClockView()
        .environment(GameRecorder())
}
