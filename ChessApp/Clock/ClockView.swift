import ChessnutProtocol
import SwiftUI

struct ClockView: View {
    @Environment(GameRecorder.self) private var recorder
    @State private var isShowingPicker = false
    @State private var isShowingFullScreen = false

    private var clock: ChessClock { recorder.clock }

    var body: some View {
        VStack(spacing: 12) {
            TimelineView(.animation(minimumInterval: 0.1, paused: !clock.isRunning)) { _ in
                HStack(spacing: 12) {
                    face(.white)
                    ClockPlayButton()
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.circle)
                        .font(.title2)
                    face(.black)
                }
            }
            .frame(height: 96)
            HStack {
                Button(clock.timeControl.label, systemImage: "timer") {
                    isShowingPicker = true
                }
                .disabled(!recorder.isEmpty)
                Spacer()
                Button("Full screen", systemImage: "arrow.up.left.and.arrow.down.right") {
                    isShowingFullScreen = true
                }
                .labelStyle(.iconOnly)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
        .sheet(isPresented: $isShowingPicker) {
            TimeControlPicker()
        }
        .fullScreenCover(isPresented: $isShowingFullScreen) {
            FullScreenClockView()
        }
        .onChange(of: clock.isRunning, initial: true) { _, isRunning in
            UIApplication.shared.isIdleTimerDisabled = isRunning
        }
        .sensoryFeedback(.impact, trigger: clock.phase)
        .sensoryFeedback(.error, trigger: clock.flagged) { _, flagged in
            flagged != nil
        }
    }

    private func face(_ side: PieceColor) -> some View {
        ClockFace(side: side, remaining: clock.remaining(for: side), phase: clock.phase, digitSize: 36)
            .clipShape(.rect(cornerRadius: 16))
            .onTapGesture {
                clock.tap(side)
            }
    }
}

struct ClockFace: View {
    let side: PieceColor
    let remaining: Duration
    let phase: ChessClock.Phase
    let digitSize: CGFloat

    private var background: AnyShapeStyle {
        switch phase {
        case .flagged(side): AnyShapeStyle(.red.opacity(0.25))
        case .running(side): AnyShapeStyle(.tint.opacity(0.25))
        case .paused(side): AnyShapeStyle(.tint.opacity(0.1))
        default: AnyShapeStyle(.fill.tertiary)
        }
    }

    var body: some View {
        VStack(spacing: 4) {
            Text(side == .white ? "White" : "Black")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text(remaining.clockText)
                .font(.system(size: digitSize, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(remaining < .seconds(10) ? Color.red : Color.primary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(background)
        .contentShape(.rect)
    }
}

struct ClockPlayButton: View {
    @Environment(GameRecorder.self) private var recorder

    var body: some View {
        switch recorder.clock.phase {
        case .idle:
            Button("Start", systemImage: "play.fill") {
                recorder.startClock()
            }
        case .running:
            Button("Pause", systemImage: "pause.fill") {
                recorder.clock.pause()
            }
        case .paused:
            Button("Resume", systemImage: "play.fill") {
                recorder.clock.resume()
            }
        case .flagged:
            Image(systemName: "flag.fill")
                .foregroundStyle(.red)
        }
    }
}

extension Duration {
    var clockText: String {
        let remaining = max(self, .zero)
        if remaining >= .seconds(3600) {
            return remaining.formatted(.time(pattern: .hourMinuteSecond(padHourToLength: 1, fractionalSecondsLength: 0, roundFractionalSeconds: .down)))
        }
        let fractionDigits = remaining < .seconds(10) ? 1 : 0
        return remaining.formatted(.time(pattern: .minuteSecond(padMinuteToLength: 1, fractionalSecondsLength: fractionDigits, roundFractionalSeconds: .down)))
    }
}

#Preview {
    ClockView()
        .environment(GameRecorder())
}
