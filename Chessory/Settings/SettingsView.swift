import SwiftUI

struct SettingsView: View {
    @Environment(GameRecorder.self) private var recorder
    @AppStorage(SettingsKey.boardTheme) private var boardTheme = BoardTheme.brown
    @AppStorage(SettingsKey.clickSound) private var clickSound = ClickSound.tactile
    @AppStorage(SettingsKey.shareLiveGames) private var sharesLiveGames = true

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
                Section {
                    Toggle(isOn: $sharesLiveGames) {
                        Label("Share live games", systemImage: "dot.radiowaves.left.and.right")
                    }
                } footer: {
                    Text("Your Game Center friends can watch your games while you play.")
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
