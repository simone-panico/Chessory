import SwiftUI

struct BoardSheet: View {
    @Environment(BoardSession.self) private var session

    var body: some View {
        NavigationStack {
            List {
                Section {
                    BatteryRing(level: session.battery, size: 120) {
                        Text(session.battery.map { "\($0)%" } ?? "")
                            .font(.system(size: 32, weight: .semibold, design: .rounded))
                            .contentTransition(.numericText())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                    .listRowBackground(Color.clear)
                }

                Section("Board") {
                    row("Firmware", session.info?.mcuVersion)
                    row("Bluetooth", session.info?.bleVersion)
                    row("Stored games", session.info.map { String($0.storedGames) })
                }

                Section {
                    Button("Disconnect", role: .destructive) {
                        session.disconnect()
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .task {
            await session.readBattery()
        }
    }

    private func row(_ title: String, _ value: String?) -> some View {
        LabeledContent(title, value: value ?? "Unknown")
    }
}

#Preview {
    BoardSheet()
        .environment(BoardSession())
}
