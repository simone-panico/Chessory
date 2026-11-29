import ChessnutProtocol
import SwiftUI

struct SoundSettingsView: View {
    @Environment(ClockSoundPlayer.self) private var sounds
    @AppStorage(SettingsKey.clickSound) private var clickSound = ClickSound.tactile

    var body: some View {
        Form {
            Section {
                Picker("Clock click", selection: $clickSound) {
                    ForEach(ClickSound.allCases) { click in
                        Text(click.title)
                            .tag(click)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("Clock click")
            } footer: {
                Text("Plays when the clock switches. The two sides sound slightly different.")
            }
        }
        .navigationTitle("Sounds")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: clickSound) { _, click in
            sounds.play(.switching(.white, click))
        }
    }
}

#Preview {
    NavigationStack {
        SoundSettingsView()
    }
    .environment(ClockSoundPlayer())
}
