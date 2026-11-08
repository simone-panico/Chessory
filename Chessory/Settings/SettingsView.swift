import SwiftUI

struct SettingsView: View {
    @Environment(GameRecorder.self) private var recorder
    @AppStorage("boardTheme") private var boardTheme = BoardTheme.brown

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        StyleView()
                    } label: {
                        LabeledContent {
                            Text(boardTheme.title)
                        } label: {
                            Label("Style", systemImage: "paintpalette")
                        }
                    }
                    NavigationLink {
                        ClockSettingsView()
                    } label: {
                        LabeledContent {
                            Text(recorder.isAutomaticClock ? "Automatic" : "Manual")
                        } label: {
                            Label("Clock", systemImage: "timer")
                        }
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView()
        .environment(GameRecorder())
}
