import ChessRules
import Testing

struct PGNTests {
    @Test func writesRosterAndMovetext() {
        var game = Game()
        game.observe("e2e4", "e7e5")
        let pgn = game.pgn(tags: PGNTags(event: "Casual game", date: "2026.09.22"))
        #expect(pgn == """
        [Event "Casual game"]
        [Site "?"]
        [Date "2026.09.22"]
        [Round "-"]
        [White "?"]
        [Black "?"]
        [Result "*"]

        1. e4 e5 *

        """)
    }

    @Test func writesResultAfterCheckmate() {
        var game = Game()
        game.observe("e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6", "h5f7")
        let pgn = game.pgn(tags: PGNTags())
        #expect(pgn.contains("[Result \"1-0\"]"))
        #expect(pgn.hasSuffix("4. Qxf7# 1-0\n"))
    }

    @Test func numbersFromBlackStart() {
        var game = Game(start: GameState.initial.playing("e2e4"))
        game.observe("e7e5", "g1f3")
        #expect(game.pgn(tags: PGNTags()).hasSuffix("1... e5 2. Nf3 *\n"))
    }

    @Test func writesSetupTagsForCustomStart() {
        let start = GameState.initial.playing("e2e4")
        let pgn = Game(start: start).pgn(tags: PGNTags())
        #expect(pgn.contains("[Result \"*\"]\n[SetUp \"1\"]\n[FEN \"\(start.fen)\"]\n\n"))
        #expect(!Game().pgn(tags: PGNTags()).contains("SetUp"))
    }

    @Test func escapesTagValues() {
        let pgn = Game().pgn(tags: PGNTags(white: "Quote \" Backslash \\"))
        #expect(pgn.contains("[White \"Quote \\\" Backslash \\\\\"]"))
    }

    @Test func wrapsMovetextAtEightyColumns() {
        var game = Game()
        for _ in 0..<30 {
            game.play("g1f3", "g8f6", "f3g1", "f6g8")
        }
        let movetext = game.pgn(tags: PGNTags()).split(separator: "\n\n")[1]
        let lines = movetext.split(separator: "\n")
        #expect(lines.count > 1)
        #expect(lines.allSatisfy { $0.count <= 80 })
        #expect(movetext.split(whereSeparator: \.isWhitespace).count == 60 * 3 + 1)
    }

    @Test func writesClockComments() {
        var game = Game()
        game.observe("e2e4", "e7e5")
        let pgn = game.pgn(tags: PGNTags(), clocks: [.seconds(298), .seconds(297)])
        #expect(pgn.hasSuffix("1. e4 {[%clk 0:04:58]} e5 {[%clk 0:04:57]} *\n"))
    }

    @Test func annotatesOnlyPliesWithClocks() {
        var game = Game()
        game.observe("e2e4", "e7e5")
        #expect(game.pgn(tags: PGNTags(), clocks: [.seconds(298)]).hasSuffix("1. e4 {[%clk 0:04:58]} e5 *\n"))
    }

    @Test func formatsClockHoursAndClampsNegative() {
        var game = Game()
        game.observe("e2e4", "e7e5")
        let pgn = game.pgn(tags: PGNTags(), clocks: [.seconds(3661), .seconds(-5)])
        #expect(pgn.hasSuffix("1. e4 {[%clk 1:01:01]} e5 {[%clk 0:00:00]} *\n"))
    }

    @Test func writesOptionalTagsAfterRosterAndOverridesResult() {
        var game = Game()
        game.observe("e2e4")
        let pgn = game.pgn(tags: PGNTags(timeControl: "300+3", termination: "time forfeit"), result: .blackWins)
        #expect(pgn.hasSuffix("""
        [Result "0-1"]
        [TimeControl "300+3"]
        [Termination "time forfeit"]

        1. e4 0-1

        """))
    }

    @Test func omitsOptionalTagsWhenAbsent() {
        let pgn = Game().pgn(tags: PGNTags())
        #expect(!pgn.contains("TimeControl"))
        #expect(!pgn.contains("Termination"))
    }
}
