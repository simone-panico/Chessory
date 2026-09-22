import SwiftUI

struct ConnectionButton: View {
    @Environment(BoardSession.self) private var session
    let onOpenBoard: () -> Void

    var body: some View {
        if session.isBusy {
            ProgressView()
        } else if session.isConnected {
            Button(action: onOpenBoard) {
                BatteryLabel(level: session.battery)
            }
        } else {
            Button("Connect") {
                session.connect()
            }
        }
    }
}

#Preview {
    NavigationStack {
        Color.clear
            .toolbar {
                ConnectionButton {}
            }
    }
    .environment(BoardSession())
}
