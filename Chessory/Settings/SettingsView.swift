import SwiftUI

struct SettingsView: View {
    @Environment(GameRecorder.self) private var recorder
    @AppStorage(SettingsKey.boardTheme) private var boardTheme = BoardTheme.brown
    @AppStorage(SettingsKey.clickSound) private var clickSound = ClickSound.tactile
    @AppStorage(SettingsKey.shareGames) private var sharesGames = true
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
                    Toggle(isOn: $sharesGames) {
                        Label("Share games", systemImage: "person.2")
                    }
                    Toggle(isOn: $sharesLiveGames) {
                        Label("Share live games", systemImage: "dot.radiowaves.left.and.right")
                    }
                } footer: {
                    Text("Your Game Center friends can see your saved games and watch while you play. Turning off Share games removes your games from iCloud sharing.")
                }
                Section {
                    Link(destination: .sourceCode) {
                        Label("Source Code", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    Link(destination: .privacyPolicy) {
                        Label("Privacy Policy", systemImage: "hand.raised")
                    }
                    NavigationLink {
                        AcknowledgementsView()
                    } label: {
                        Label("Acknowledgements", systemImage: "doc.text")
                    }
                } footer: {
                    Text("Chessory is free software under the GNU General Public License v3 or later and comes without any warranty.")
                }
            }
            .navigationTitle("Settings")
        }
    }
}

private extension URL {
    static let sourceCode = URL(string: "https://github.com/simone-panico/Chessory")!
    static let privacyPolicy = URL(string: "https://github.com/simone-panico/Chessory/blob/main/PRIVACY.md")!
}

#Preview {
    SettingsView()
        .environment(GameRecorder())
        .environment(ClockSoundPlayer())
}
