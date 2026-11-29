import ChessRules
import Foundation

nonisolated extension PGNTags {
    var start: Date? {
        let date = date.split(separator: ".").compactMap { Int($0) }
        guard date.count == 3 else { return nil }
        var components = DateComponents(year: date[0], month: date[1], day: date[2])
        let time = (time ?? "").split(separator: ":").compactMap { Int($0) }
        if time.count == 3 {
            (components.hour, components.minute, components.second) = (time[0], time[1], time[2])
        }
        return Calendar.current.date(from: components)
    }

    mutating func stamp(_ start: Date) {
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: start)
        date = String(format: "%04d.%02d.%02d", components.year!, components.month!, components.day!)
        time = String(format: "%02d:%02d:%02d", components.hour!, components.minute!, components.second!)
    }
}
