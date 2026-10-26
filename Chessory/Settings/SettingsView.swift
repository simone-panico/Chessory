import SwiftUI

struct SettingsView: View {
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
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView()
}
