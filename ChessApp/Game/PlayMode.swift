import SwiftUI

enum PlayMode: String, CaseIterable, Identifiable {
    case board, clockOnly

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .board: "Board + Clock"
        case .clockOnly: "Clock only"
        }
    }
}
