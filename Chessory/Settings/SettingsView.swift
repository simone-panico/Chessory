import SwiftUI

struct SettingsView: View {
    @Environment(GameRecorder.self) private var recorder
    @AppStorage(SettingsKey.boardTheme) private var boardTheme = BoardTheme.brown
    @AppStorage(SettingsKey.clickSound) private var clickSound = ClickSound.tactile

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
                        SoundSettingsView()
                    } label: {
                        LabeledContent {
                            Text(clickSound.title)
                        } label: {
                            Label("Sounds", systemImage: "speaker.wave.2")
                        }
                    }
                    NavigationLink {
                        ClockSettingsView()
                    } label: {
                        LabeledContent {
                            Text(recorder.clockSettings.isAutomatic ? "Automatic" : "Manual")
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
        .environment(ClockSoundPlayer())
}
