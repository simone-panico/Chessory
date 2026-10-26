import SwiftUI

enum BoardTheme: String, CaseIterable, Identifiable {
    case brown, green, blue, purple, gray

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .brown: "Brown"
        case .green: "Green"
        case .blue: "Blue"
        case .purple: "Purple"
        case .gray: "Gray"
        }
    }

    var light: Color {
        switch self {
        case .brown: Color(red: 240 / 255, green: 217 / 255, blue: 181 / 255)
        case .green: Color(red: 238 / 255, green: 238 / 255, blue: 210 / 255)
        case .blue: Color(red: 222 / 255, green: 227 / 255, blue: 230 / 255)
        case .purple: Color(red: 239 / 255, green: 239 / 255, blue: 239 / 255)
        case .gray: Color(red: 224 / 255, green: 224 / 255, blue: 224 / 255)
        }
    }

    var dark: Color {
        switch self {
        case .brown: Color(red: 181 / 255, green: 136 / 255, blue: 99 / 255)
        case .green: Color(red: 118 / 255, green: 150 / 255, blue: 86 / 255)
        case .blue: Color(red: 140 / 255, green: 162 / 255, blue: 173 / 255)
        case .purple: Color(red: 136 / 255, green: 119 / 255, blue: 183 / 255)
        case .gray: Color(red: 136 / 255, green: 136 / 255, blue: 136 / 255)
        }
    }
}

extension EnvironmentValues {
    @Entry var boardTheme = BoardTheme.brown
}
