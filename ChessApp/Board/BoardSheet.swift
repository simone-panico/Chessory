import SwiftUI

struct BoardSheet: View {
    @Environment(BoardSession.self) private var session

    var body: some View {
        Button("Disconnect", role: .destructive) {
            session.disconnect()
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .presentationDetents([.medium])
    }
}

#Preview {
    BoardSheet()
        .environment(BoardSession())
}
