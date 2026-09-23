import ChessnutProtocol

public struct PGNTags: Equatable, Sendable {
    public var event: String
    public var site: String
    public var date: String
    public var round: String
    public var white: String
    public var black: String

    public init(
        event: String = "?",
        site: String = "?",
        date: String = "????.??.??",
        round: String = "-",
        white: String = "?",
        black: String = "?"
    ) {
        self.event = event
        self.site = site
        self.date = date
        self.round = round
        self.white = white
        self.black = black
    }
}

extension Game {
    public func pgn(tags: PGNTags) -> String {
        let setup = start == .initial ? [] : [("SetUp", "1"), ("FEN", start.fen)]
        let roster = [
            ("Event", tags.event),
            ("Site", tags.site),
            ("Date", tags.date),
            ("Round", tags.round),
            ("White", tags.white),
            ("Black", tags.black),
            ("Result", result.rawValue),
        ] + setup
        let header = roster.map { "[\($0.0) \"\(Self.escaped($0.1))\"]" }.joined(separator: "\n")
        return header + "\n\n" + Self.wrapped(movetextTokens, width: 80) + "\n"
    }

    private var movetextTokens: [String] {
        var tokens: [String] = []
        var before = start
        for ply in plies {
            if before.sideToMove == .white {
                tokens.append("\(before.fullmoveNumber).")
            } else if tokens.isEmpty {
                tokens.append("\(before.fullmoveNumber)...")
            }
            tokens.append(ply.san)
            before = ply.state
        }
        tokens.append(result.rawValue)
        return tokens
    }

    private static func escaped(_ value: String) -> String {
        value
            .replacing("\\", with: "\\\\")
            .replacing("\"", with: "\\\"")
    }

    private static func wrapped(_ tokens: [String], width: Int) -> String {
        var lines: [String] = []
        var line = ""
        for token in tokens {
            if line.isEmpty {
                line = token
            } else if line.count + 1 + token.count > width {
                lines.append(line)
                line = token
            } else {
                line += " " + token
            }
        }
        lines.append(line)
        return lines.joined(separator: "\n")
    }
}
