import ChessnutProtocol

public struct PGNTags: Equatable, Sendable {
    public var event: String
    public var site: String
    public var date: String
    public var time: String?
    public var round: String
    public var white: String
    public var black: String
    public var timeControl: String?
    public var termination: String?

    public init(
        event: String = "?",
        site: String = "?",
        date: String = "????.??.??",
        time: String? = nil,
        round: String = "-",
        white: String = "?",
        black: String = "?",
        timeControl: String? = nil,
        termination: String? = nil
    ) {
        self.event = event
        self.site = site
        self.date = date
        self.time = time
        self.round = round
        self.white = white
        self.black = black
        self.timeControl = timeControl
        self.termination = termination
    }
}

extension Game {
    public func pgn(tags: PGNTags, result: GameResult? = nil, clocks: [Duration] = []) -> String {
        let result = result ?? self.result
        let setup = start == .initial ? [] : [("SetUp", "1"), ("FEN", start.fen)]
        var roster = [
            ("Event", tags.event),
            ("Site", tags.site),
            ("Date", tags.date),
            ("Round", tags.round),
            ("White", tags.white),
            ("Black", tags.black),
            ("Result", result.rawValue),
        ] + setup
        if let time = tags.time {
            roster.append(("Time", time))
        }
        if let timeControl = tags.timeControl {
            roster.append(("TimeControl", timeControl))
        }
        if let termination = tags.termination {
            roster.append(("Termination", termination))
        }
        let header = roster.map { "[\($0.0) \"\(Self.escaped($0.1))\"]" }.joined(separator: "\n")
        return header + "\n\n" + Self.wrapped(movetextTokens(result: result, clocks: clocks), width: 80) + "\n"
    }

    private func movetextTokens(result: GameResult, clocks: [Duration]) -> [String] {
        var tokens: [String] = []
        var before = start
        for (index, ply) in plies.enumerated() {
            if before.sideToMove == .white {
                tokens.append("\(before.fullmoveNumber).")
            } else if tokens.isEmpty {
                tokens.append("\(before.fullmoveNumber)...")
            }
            tokens.append(ply.san)
            if index < clocks.count {
                tokens.append("{[%clk \(Self.clock(clocks[index]))]}")
            }
            before = ply.state
        }
        tokens.append(result.rawValue)
        return tokens
    }

    private static func clock(_ remaining: Duration) -> String {
        let seconds = max(0, remaining.components.seconds)
        return "\(seconds / 3600):\(padded(seconds / 60 % 60)):\(padded(seconds % 60))"
    }

    private static func padded(_ value: Int64) -> String {
        value < 10 ? "0\(value)" : "\(value)"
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
