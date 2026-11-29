import Foundation

extension Duration {
    var clockText: String {
        let remaining = max(self, .zero)
        if remaining >= .seconds(3600) {
            return remaining.formatted(.time(pattern: .hourMinuteSecond(padHourToLength: 1, fractionalSecondsLength: 0, roundFractionalSeconds: .down)))
        }
        let fractionDigits = remaining < .seconds(10) ? 1 : 0
        return remaining.formatted(.time(pattern: .minuteSecond(padMinuteToLength: 1, fractionalSecondsLength: fractionDigits, roundFractionalSeconds: .down)))
    }
}
