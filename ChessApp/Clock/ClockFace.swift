import ChessnutProtocol
import SwiftUI

struct ClockFace: View {
    let side: PieceColor
    let remaining: Duration
    let phase: ChessClock.Phase
    let caption: String?
    @State private var isPulsing = false

    private var isLowTime: Bool {
        phase == .running(side) && remaining < .seconds(10)
    }

    private var background: AnyShapeStyle {
        switch phase {
        case .flagged(side): AnyShapeStyle(.red.opacity(0.25))
        case .running(side) where isLowTime: AnyShapeStyle(.clear)
        case .running(side): AnyShapeStyle(.tint.opacity(0.25))
        case .paused(side): AnyShapeStyle(.tint.opacity(0.1))
        default: AnyShapeStyle(.fill.tertiary)
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            Text(remaining.clockText)
                .font(.system(size: 120, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(remaining < .seconds(10) ? Color.red : Color.primary)
            Text(caption ?? "")
                .font(.title3.weight(.medium))
                .foregroundStyle(.secondary)
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            if isLowTime {
                Color.red.opacity(0.5)
                    .opacity(isPulsing ? 1 : 0.3)
            }
        }
        .background(background)
        .contentShape(.rect)
        .onChange(of: isLowTime, initial: true) { _, isLowTime in
            if isLowTime {
                withAnimation(.easeInOut(duration: 0.5).repeatForever()) {
                    isPulsing = true
                }
            } else {
                withAnimation {
                    isPulsing = false
                }
            }
        }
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
        case .paused where recorder.isOver:
            Image(systemName: "flag.checkered")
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

extension PieceColor {
    var name: String {
        self == .white ? "White" : "Black"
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
    VStack(spacing: 2) {
        ClockFace(side: .black, remaining: .seconds(183), phase: .idle, caption: "Tap to start")
        ClockFace(side: .white, remaining: .seconds(7.4), phase: .flagged(.white), caption: "Black wins on time")
    }
}
