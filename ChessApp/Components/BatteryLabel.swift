import SwiftUI

struct BatteryLabel: View {
    let level: Int?

    var body: some View {
        if let level {
            Label("\(level)%", systemImage: symbol(for: level))
                .labelStyle(.titleAndIcon)
        } else {
            Text("Connected")
        }
    }

    private func symbol(for level: Int) -> String {
        switch level {
        case ..<13: "battery.0percent"
        case ..<38: "battery.25percent"
        case ..<63: "battery.50percent"
        case ..<88: "battery.75percent"
        default: "battery.100percent"
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        BatteryLabel(level: 5)
        BatteryLabel(level: 42)
        BatteryLabel(level: 100)
        BatteryLabel(level: nil)
    }
}
