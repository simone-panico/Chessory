import SwiftUI

struct BatteryRing<Center: View>: View {
    let level: Int?
    var size: CGFloat = 24
    @ViewBuilder let center: () -> Center

    private var fraction: Double {
        Double(level ?? 0) / 100
    }

    private var ringColor: Color {
        switch level ?? 0 {
        case ..<20: .red
        case ..<40: .orange
        default: .green
        }
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(.quaternary, lineWidth: size / 8)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(ringColor, style: StrokeStyle(lineWidth: size / 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
            center()
                .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
        }
        .frame(width: size, height: size)
        .animation(.default, value: level)
        .accessibilityLabel(level.map { "Battery \($0) percent" } ?? "Connected")
    }
}

extension BatteryRing where Center == Image {
    init(level: Int?, size: CGFloat = 24) {
        self.init(level: level, size: size) {
            Image(systemName: "checkerboard.rectangle")
        }
    }
}

#Preview {
    VStack(spacing: 32) {
        HStack(spacing: 24) {
            BatteryRing(level: 8)
            BatteryRing(level: 30)
            BatteryRing(level: 65)
            BatteryRing(level: 100)
            BatteryRing(level: nil)
        }
        BatteryRing(level: 87, size: 120) {
            Text("87%")
                .font(.system(size: 32, weight: .semibold, design: .rounded))
        }
    }
    .padding()
}
