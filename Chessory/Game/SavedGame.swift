import ChessRules
import Foundation
import SwiftData

@Model
final class SavedGame {
    var id = UUID()
    var date = Date.now
    var moves: [String] = []
    var pgn = ""
    var isTimeForfeit = false
    private var resultValue = GameResult.ongoing.rawValue
    private var timeControlValue: String?
    private var clockSeconds: [Double] = []

    init(id: UUID) {
        self.id = id
    }

    var result: GameResult {
        get { GameResult(rawValue: resultValue) ?? .ongoing }
        set { resultValue = newValue.rawValue }
    }

    var timeControl: TimeControl? {
        get { timeControlValue.flatMap(TimeControl.init(rawValue:)) }
        set { timeControlValue = newValue?.rawValue }
    }

    var clocks: [Duration] {
        get { clockSeconds.map { .seconds($0) } }
        set { clockSeconds = newValue.map { $0 / .seconds(1) } }
    }

    var moveCount: Int {
        (moves.count + 1) / 2
    }

    var title: String {
        switch result {
        case .whiteWins: isTimeForfeit ? "White won on time" : "White won"
        case .blackWins: isTimeForfeit ? "Black won on time" : "Black won"
        case .draw: "Draw"
        case .ongoing: "Unfinished"
        }
    }
}
