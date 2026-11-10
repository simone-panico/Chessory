import SwiftUI

struct SettingsView: View {
    @AppStorage("boardTheme") private var boardTheme = BoardTheme.brown
    @AppStorage("clickSound") private var clickSound = ClickSound.tactile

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
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView()
        .environment(ClockSoundPlayer())
}
