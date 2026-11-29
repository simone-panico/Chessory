import SwiftUI

struct TimeControlPicker: View {
    @Environment(GameRecorder.self) private var recorder
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var clock = recorder.clock
        NavigationStack {
            Form {
                HStack {
                    Picker("Minutes", selection: $clock.timeControl.minutes) {
                        ForEach(1...120, id: \.self) { minutes in
                            Text("\(minutes) min").tag(minutes)
                        }
                    }
                    Picker("Increment", selection: $clock.timeControl.incrementSeconds) {
                        ForEach(0...60, id: \.self) { seconds in
                            Text("+\(seconds) s").tag(seconds)
                        }
                    }
                }
                .pickerStyle(.wheel)
                .labelsHidden()
            }
            .navigationTitle("Time control")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Done") {
                    dismiss()
                }
            }
        }
        .frame(minWidth: 320, minHeight: 300)
        .presentationDetents([.medium])
    }
}

#Preview {
    TimeControlPicker()
        .environment(GameRecorder())
}
