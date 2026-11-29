import ChessRules
import SwiftUI

struct PowerOnIllustration: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "dot.radiowaves.up.forward")
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(.tint)
                .symbolEffect(.variableColor.iterative.reversing)
            ElectronicBoard(showsPieces: false)
                .frame(width: 200, height: 200)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "power")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(.green, in: .circle)
                        .background {
                            PulseRing(shape: Circle(), scale: 1.6)
                                .tint(.green)
                        }
                        .offset(x: 16, y: 16)
                }
        }
    }
}

struct ConnectIllustration: View {
    var body: some View {
        PhoneFrame {
            VStack(spacing: 8) {
                Text("New game")
                    .font(.system(size: 9, weight: .semibold))
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.accentColor.opacity(0.12))
                    .frame(height: 52)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 5), spacing: 4) {
                    ForEach(0..<10, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(index == 5 ? Color.accentColor : Color(.tertiarySystemFill))
                            .frame(height: 12)
                    }
                }
                Spacer()
                Label("Connect board", systemImage: "dot.radiowaves.left.and.right")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(.tint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .glassEffect()
                    .background {
                        PulseRing(shape: Capsule(), scale: 1.3)
                    }
                    .overlay {
                        TapHand()
                            .offset(x: 32, y: 22)
                    }
                    .zIndex(1)
                Label("Start game", systemImage: "play.fill")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 26)
                    .background(Color.accentColor, in: .capsule)
            }
            .padding(.horizontal, 14)
            .padding(.top, 34)
            .padding(.bottom, 18)
        }
    }
}

struct BluetoothIllustration: View {
    var body: some View {
        PhoneFrame {
            ZStack {
                Color.black.opacity(0.25)
                VStack(spacing: 10) {
                    VStack(spacing: 4) {
                        Text("“Chessory” Would Like to Use Bluetooth")
                            .font(.system(size: 10, weight: .semibold))
                        Text("Chessory uses Bluetooth to connect to your Chessnut board.")
                            .font(.system(size: 8))
                            .foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)
                    HStack(spacing: 6) {
                        Text("Don't Allow")
                            .frame(maxWidth: .infinity, minHeight: 24)
                            .background(Color(.tertiarySystemFill), in: .capsule)
                        Text("Allow")
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 24)
                            .background(Color.accentColor, in: .capsule)
                            .background {
                                PulseRing(shape: Capsule(), scale: 1.3)
                            }
                            .overlay {
                                TapHand()
                                    .offset(x: 22, y: 22)
                            }
                    }
                    .font(.system(size: 8.5, weight: .semibold))
                }
                .padding(12)
                .background(.regularMaterial, in: .rect(cornerRadius: 18))
                .padding(.horizontal, 10)
            }
        }
    }
}

struct PiecesIllustration: View {
    var body: some View {
        VStack(spacing: 20) {
            ElectronicBoard(showsPieces: true)
                .frame(width: 220, height: 220)
            HStack(spacing: 6) {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)
                Text("Board ready")
                    .foregroundStyle(.green)
            }
            .font(.footnote.weight(.medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .glassEffect()
        }
    }
}

struct ClockIllustration: View {
    var body: some View {
        PhoneFrame {
            VStack(spacing: 6) {
                half(side: "White", isRunning: true)
                    .rotationEffect(.degrees(180))
                half(side: "Black", isRunning: false)
                    .overlay(alignment: .bottomTrailing) {
                        TapHand()
                            .padding(20)
                    }
            }
            .padding(.horizontal, 10)
            .padding(.top, 32)
            .padding(.bottom, 14)
        }
    }

    private func half(side: LocalizedStringKey, isRunning: Bool) -> some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(isRunning ? Color.accentColor.opacity(0.3) : Color(.tertiarySystemFill))
            .overlay {
                VStack(spacing: 2) {
                    Text("5:00")
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(side)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
    }
}

private struct ElectronicBoard: View {
    @Environment(\.boardTheme) private var theme
    let showsPieces: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 22)
            .fill(Color(white: 0.18))
            .overlay {
                squares
                    .clipShape(.rect(cornerRadius: 4))
                    .padding(14)
            }
            .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
    }

    @ViewBuilder
    private var squares: some View {
        if showsPieces {
            BoardView(state: .initial)
                .allowsHitTesting(false)
        } else {
            Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                ForEach(0..<8, id: \.self) { rank in
                    GridRow {
                        ForEach(0..<8, id: \.self) { file in
                            Rectangle()
                                .fill((rank + file).isMultiple(of: 2) ? theme.light : theme.dark)
                        }
                    }
                }
            }
        }
    }
}

private struct PhoneFrame<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .frame(width: 160, height: 300)
            .background(Color(.systemBackground))
            .clipShape(.rect(cornerRadius: 30))
            .overlay {
                RoundedRectangle(cornerRadius: 30)
                    .strokeBorder(Color(.label), lineWidth: 5)
            }
            .overlay(alignment: .top) {
                Capsule()
                    .fill(Color(.label))
                    .frame(width: 46, height: 13)
                    .padding(.top, 11)
            }
            .shadow(color: .black.opacity(0.15), radius: 14, y: 8)
    }
}

private struct PulseRing<S: Shape>: View {
    let shape: S
    let scale: CGFloat

    var body: some View {
        shape
            .stroke(.tint, lineWidth: 3)
            .phaseAnimator([false, true]) { content, isExpanded in
                content
                    .scaleEffect(isExpanded ? scale : 1)
                    .opacity(isExpanded ? 0 : 0.9)
            } animation: { isExpanded in
                isExpanded ? .easeOut(duration: 1.2) : nil
            }
    }
}

private struct TapHand: View {
    var body: some View {
        Image(systemName: "hand.point.up.left.fill")
            .font(.system(size: 26))
            .foregroundStyle(Color(.label))
            .shadow(color: Color(.systemBackground), radius: 1)
            .symbolEffect(.bounce, options: .repeating)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 48) {
            PowerOnIllustration()
            ConnectIllustration()
            BluetoothIllustration()
            PiecesIllustration()
            ClockIllustration()
        }
        .padding(40)
    }
}
