import SwiftUI

enum GamePane: String, CaseIterable, Identifiable {
    case board, moves

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .board: "Board"
        case .moves: "Moves"
        }
    }
}

struct GamePanePicker: View {
    @Binding var selection: GamePane

    var body: some View {
        Picker("View", selection: $selection) {
            ForEach(GamePane.allCases) { pane in
                Text(pane.title).tag(pane)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}
