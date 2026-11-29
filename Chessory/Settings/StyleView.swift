import ChessRules
import SwiftUI

struct StyleView: View {
    @AppStorage(SettingsKey.boardTheme) private var boardTheme = BoardTheme.brown
    private let preview = Game(san: ["e4", "e5", "Nf3"])

    var body: some View {
        Form {
            Section("Board") {
                BoardView(state: preview.state, lastMove: preview.plies.last?.move)
                    .environment(\.boardTheme, boardTheme)
                    .clipShape(.rect(cornerRadius: 8))
                    .frame(maxWidth: 240)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                Picker("Color", selection: $boardTheme) {
                    ForEach(BoardTheme.allCases) { theme in
                        Label {
                            Text(theme.title)
                        } icon: {
                            BoardThemeSwatch(theme: theme)
                        }
                        .tag(theme)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        }
        .navigationTitle("Style")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct BoardThemeSwatch: View {
    let theme: BoardTheme

    var body: some View {
        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            GridRow {
                theme.light
                theme.dark
            }
            GridRow {
                theme.dark
                theme.light
            }
        }
        .frame(width: 24, height: 24)
        .clipShape(.rect(cornerRadius: 5))
    }
}

#Preview {
    NavigationStack {
        StyleView()
    }
}
