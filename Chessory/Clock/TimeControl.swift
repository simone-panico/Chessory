nonisolated struct TimeControl: Hashable, RawRepresentable, Sendable {
    var base: Duration
    var increment: Duration

    init(base: Duration, increment: Duration) {
        self.base = base
        self.increment = increment
    }

    init(minutes: Int, increment: Int) {
        self.init(base: .seconds(minutes * 60), increment: .seconds(increment))
    }

    init?(rawValue: String) {
        let parts = rawValue.split(separator: "+")
        guard parts.count == 2, let base = Int(parts[0]), let increment = Int(parts[1]) else { return nil }
        self.init(base: .seconds(base), increment: .seconds(increment))
    }

    var rawValue: String {
        "\(base.components.seconds)+\(increment.components.seconds)"
    }

    var minutes: Int {
        get { Int(base.components.seconds) / 60 }
        set { base = .seconds(newValue * 60) }
    }

    var incrementSeconds: Int {
        get { Int(increment.components.seconds) }
        set { increment = .seconds(newValue) }
    }

    var label: String {
        "\(minutes)+\(incrementSeconds)"
    }

    var category: String {
        switch base.components.seconds + 40 * increment.components.seconds {
        case ..<180: "Bullet"
        case ..<480: "Blitz"
        case ..<1500: "Rapid"
        default: "Classical"
        }
    }

    static let presets = [
        TimeControl(minutes: 1, increment: 0),
        TimeControl(minutes: 3, increment: 0),
        TimeControl(minutes: 3, increment: 2),
        TimeControl(minutes: 3, increment: 5),
        TimeControl(minutes: 5, increment: 0),
        TimeControl(minutes: 5, increment: 3),
        TimeControl(minutes: 10, increment: 0),
        TimeControl(minutes: 15, increment: 10),
        TimeControl(minutes: 30, increment: 0),
    ]
    static let `default` = TimeControl(minutes: 5, increment: 3)
    static let storageKey = "timeControl"
}
