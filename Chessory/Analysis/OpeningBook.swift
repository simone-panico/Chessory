import ChessRules
import Foundation

struct OpeningBook {
    static let shared = OpeningBook()

    private let names: [String: String]

    init() {
        let url = Bundle.main.url(forResource: "Openings", withExtension: "tsv")!
        let text = try! String(contentsOf: url, encoding: .utf8)
        names = Dictionary(uniqueKeysWithValues: text.split(separator: "\n").map { line in
            let fields = line.split(separator: "\t", maxSplits: 1)
            return (String(fields[0]), String(fields[1]))
        })
    }

    func name(of state: GameState) -> String? {
        names[state.fen.split(separator: " ").prefix(3).joined(separator: " ")]
    }
}
