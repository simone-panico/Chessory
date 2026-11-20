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
            if recorder.isAutomaticClock {
                Section {
                    Stepper(value: $recorder.switchDelayMilliseconds, in: 100...1000, step: 50) {
                        LabeledContent("Switch delay", value: "\(recorder.switchDelayMilliseconds) ms")
                    }
                } footer: {
                    Text("How long the board has to stay still before the clock switches. Raise it if sliding a piece switches the clock too early. The switch counts from the moment the piece was placed, so the delay costs nobody time.")
                }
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
