import ChessnutProtocol

public struct PGNGame: Equatable, Sendable {
    public let tags: PGNTags
    public let game: Game
    public let result: GameResult
    public let clocks: [Duration]

    public static func all(in text: String) -> [PGNGame] {
        var games: [PGNGame] = []
        var builder = Builder()
        var scanner = Scanner(text)
        for token in scanner.tokens() {
            switch token {
            case .tag(let key, let value):
                if builder.hasMovetext {
                    games.append(builder.finished())
                    builder = Builder()
                }
                builder.tags[key] = value
            case .result:
                builder.apply(token)
                games.append(builder.finished())
                builder = Builder()
            case .comment, .move:
                builder.apply(token)
            }
        }
        if builder.hasMovetext || !builder.tags.isEmpty {
            games.append(builder.finished())
        }
        return games
    }
}

private enum Token {
    case tag(String, String)
    case comment(String)
    case move(String)
    case result(GameResult)
}

private struct Builder {
    var tags: [String: String] = [:]
    private var game = Game()
    private var result: GameResult?
    private var clocks: [Duration] = []
    private(set) var hasMovetext = false
    private var isBroken = false

    mutating func apply(_ token: Token) {
        if case .comment = token, !hasMovetext {
            return
        }
        if !hasMovetext {
            hasMovetext = true
            game = Game(start: tags["FEN"].flatMap(GameState.init(fen:)) ?? .initial)
        }
        switch token {
        case .move(let san):
            guard !isBroken, let move = game.state.move(san: san) else {
                isBroken = true
                return
            }
            game.play(move)
        case .comment(let text):
            if !isBroken, clocks.count == game.plies.count - 1, let clock = Self.clock(in: text) {
                clocks.append(clock)
            }
        case .result(let result):
            self.result = result
        case .tag:
            break
        }
    }

    func finished() -> PGNGame {
        PGNGame(
            tags: PGNTags(tags),
            game: game,
            result: result ?? tags["Result"].flatMap(GameResult.init(rawValue:)) ?? game.result,
            clocks: clocks
        )
    }

    private static func clock(in comment: String) -> Duration? {
        guard let match = comment.firstMatch(of: /\[%clk\s+(\d+):(\d+):(\d+(?:\.\d+)?)\]/),
              let hours = Int(match.1), let minutes = Int(match.2), let seconds = Double(match.3),
              hours < 1000, minutes < 60, seconds < 60 else { return nil }
        return .seconds(hours * 3600 + minutes * 60) + .seconds(seconds)
    }
}

private extension PGNTags {
    init(_ pairs: [String: String]) {
        self.init(
            event: pairs["Event"] ?? "?",
            site: pairs["Site"] ?? "?",
            date: pairs["Date"] ?? "????.??.??",
            time: pairs["Time"],
            round: pairs["Round"] ?? "-",
            white: pairs["White"] ?? "?",
            black: pairs["Black"] ?? "?",
            timeControl: pairs["TimeControl"],
            termination: pairs["Termination"]
        )
    }
}

private struct Scanner {
    private let characters: [Character]
    private var index = 0

    init(_ text: String) {
        characters = Array(text)
    }

    private var current: Character? {
        index < characters.count ? characters[index] : nil
    }

    mutating func tokens() -> [Token] {
        var tokens: [Token] = []
        while let character = current {
            switch character {
            case "[":
                if let tag = tag() { tokens.append(tag) }
            case "{":
                index += 1
                tokens.append(.comment(read { $0 != "}" }))
                index += 1
            case ";", "%":
                _ = read { !$0.isNewline }
            case "(":
                skipVariation()
            case "$":
                index += 1
                _ = read(\.isNumber)
            case ")", "]", "}":
                index += 1
            case _ where character.isWhitespace:
                index += 1
            default:
                if let token = word() { tokens.append(token) }
            }
        }
        return tokens
    }

    private mutating func read(_ predicate: (Character) -> Bool) -> String {
        var text = ""
        while let character = current, predicate(character) {
            text.append(character)
            index += 1
        }
        return text
    }

    private mutating func tag() -> Token? {
        index += 1
        _ = read(\.isWhitespace)
        let key = read { !$0.isWhitespace && $0 != "\"" && $0 != "]" }
        _ = read(\.isWhitespace)
        var value = ""
        if current == "\"" {
            index += 1
            while let character = current, character != "\"" {
                index += 1
                if character == "\\", let escaped = current {
                    value.append(escaped)
                    index += 1
                } else {
                    value.append(character)
                }
            }
            index += 1
        }
        _ = read { $0 != "]" }
        index += 1
        return key.isEmpty ? nil : .tag(key, value)
    }

    private mutating func skipVariation() {
        var depth = 0
        while let character = current {
            index += 1
            switch character {
            case "(":
                depth += 1
            case ")":
                depth -= 1
                if depth == 0 { return }
            case "{":
                _ = read { $0 != "}" }
                index += 1
            case ";":
                _ = read { !$0.isNewline }
            default:
                break
            }
        }
    }

    private mutating func word() -> Token? {
        let text = read { !$0.isWhitespace && !"[]{}();$".contains($0) }
        if let result = GameResult(rawValue: text) {
            return .result(result)
        }
        let san = text.hasPrefix("0-0") ? text : String(text.drop { $0.isNumber || $0 == "." })
        return san.isEmpty ? nil : .move(san)
    }
}
