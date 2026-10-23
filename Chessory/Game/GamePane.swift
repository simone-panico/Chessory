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
