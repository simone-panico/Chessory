import SwiftUI

struct ClockSettingsView: View {
    @Environment(GameRecorder.self) private var recorder

    var body: some View {
        @Bindable var recorder = recorder
        Form {
            Section {
                Toggle("Automatic clock", isOn: $recorder.isAutomaticClock)
            } footer: {
                Text("The clock switches by itself after every legal move on the board and starts with White's first move.")
            }
        }
        .navigationTitle("Clock")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        ClockSettingsView()
    }
    .environment(GameRecorder())
}
