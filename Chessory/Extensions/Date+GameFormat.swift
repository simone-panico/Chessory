import Foundation

extension FormatStyle where Self == Date.FormatStyle {
    static var gameDate: Date.FormatStyle {
        .dateTime.day().month().year().hour().minute()
    }
}
