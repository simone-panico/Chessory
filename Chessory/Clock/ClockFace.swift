import ChessnutProtocol
import ChessRules
import SwiftUI

struct ClockFace: View {
    let side: PieceColor
    let remaining: Duration
    let phase: ChessClock.Phase
    let caption: String?
    var isFlipped = false
    var player: Player?
    var showsColor = false
    @State private var isPulsing = false

    private var isLowTime: Bool {
        phase == .running(side) && remaining < .seconds(10)
    }

    private var tint: Color {
        switch phase {
        case .flagged(side): .red.opacity(0.3)
        case .running(side) where isLowTime: .red.opacity(0.3)
        case .running(side): .accentColor.opacity(0.3)
        case .paused(side): .accentColor.opacity(0.12)
        default: .clear
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let isCompact = geometry.size.height < 240

            VStack(spacing: 8) {
                if player != nil || showsColor {
                    identity(size: min(88, geometry.size.height * 0.2))
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
                Text(remaining.clockText)
                    .font(.system(size: min(120, geometry.size.height * 0.36), weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(remaining < .seconds(10) ? Color.red : Color.primary)
                    .contentTransition(.identity)
                Text(caption ?? "")
                    .font(isCompact ? .subheadline.weight(.medium) : .title3.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .contentTransition(.opacity)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, isCompact ? 12 : 24)
            .frame(width: geometry.size.width, height: geometry.size.height)
            .rotationEffect(.degrees(isFlipped ? 180 : 0))
        }
        .background {
            let shape = ConcentricRectangle(corners: .concentric(minimum: 32))
            shape.fill(.clear)
                .glassEffect(.regular.tint(tint), in: shape)
            shape.fill(.red.opacity(isPulsing ? 0.18 : 0))
        }
        .contentShape(ConcentricRectangle(corners: .concentric(minimum: 32)))
        .onChange(of: isLowTime, initial: true) { _, shouldPulse in
            if shouldPulse {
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

    private func identity(size: CGFloat) -> some View {
        VStack(spacing: 6) {
            if let player {
                PlayerAvatar(player: player, size: size, side: showsColor ? side : nil)
            } else {
                Image(Piece(color: side, kind: .king).assetName)
                    .resizable()
                    .frame(width: size, height: size)
            }
            Text(player?.name ?? side.name)
                .font(.headline)
                .lineLimit(1)
        }
    }
}

struct ClockPlayButton: View {
    @Environment(GameRecorder.self) private var recorder
    let onRefused: (GameRecorder.PressBlock) -> Void

    var body: some View {
        switch recorder.clock.phase {
        case .idle:
            Button("Start", systemImage: "play.fill") {
                if let block = recorder.startClock() {
                    onRefused(block)
                }
            }
        case .running:
            Button("Pause", systemImage: "pause.fill") {
                recorder.pauseClock()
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

nonisolated extension PieceColor {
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
        ClockFace(side: .black, remaining: .seconds(183), phase: .idle, caption: "Tap to start", isFlipped: true)
        ClockFace(side: .white, remaining: .seconds(7.4), phase: .flagged(.white), caption: "Black wins on time")
    }
}
