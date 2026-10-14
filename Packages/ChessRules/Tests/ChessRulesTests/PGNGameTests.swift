import ChessRules
import Testing

struct PGNGameTests {
    @Test func roundTripsTagsMovesClocksAndResult() {
        var game = Game()
        game.play("e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g8f6", "h5f7")
        let tags = PGNTags(event: "Casual game", date: "2026.10.07", time: "14:49:30", timeControl: "300+3", termination: "normal")
        let clocks: [Duration] = [.seconds(300), .seconds(298), .seconds(297), .seconds(290), .seconds(288), .seconds(280), .seconds(279)]
        let parsed = PGNGame.all(in: game.pgn(tags: tags, clocks: clocks))
        #expect(parsed.count == 1)
        #expect(parsed[0].tags == tags)
        #expect(parsed[0].game == game)
        #expect(parsed[0].result == .whiteWins)
        #expect(parsed[0].clocks == clocks)
    }

    @Test func splitsMultipleGames() {
        let text = """
        [Event "First"]
        [Result "1-0"]

        1. e4 e5 1-0

        [Event "Second"]
        [Result "*"]

        1. d4 d5 2. c4 *

        """
        let games = PGNGame.all(in: text)
        #expect(games.map(\.tags.event) == ["First", "Second"])
        #expect(games.map(\.game.sanMoves) == [["e4", "e5"], ["d4", "d5", "c4"]])
        #expect(games.map(\.result) == [.whiteWins, .ongoing])
    }

    @Test func splitsHeaderlessGamesAtResults() {
        let games = PGNGame.all(in: "1. e4 e5 1-0\n\n1. d4 d5 0-1")
        #expect(games.map(\.game.sanMoves) == [["e4", "e5"], ["d4", "d5"]])
        #expect(games.map(\.result) == [.whiteWins, .blackWins])
    }

    @Test func ignoresCommentsVariationsAnnotationsAndNumbering() {
        let text = """
        [Event "?"]

        1.e4 {king's pawn} e5!? 2. Nf3 (2. Nc3 Nf6 {a comment (with parens)}) Nc6 $1 3. Bb5 ; a line comment
        a6 4. 0-0 *
        """
        let games = PGNGame.all(in: text)
        #expect(games.count == 1)
        #expect(games[0].game.sanMoves == ["e4", "e5", "Nf3", "Nc6", "Bb5", "a6", "O-O"])
        #expect(games[0].clocks.isEmpty)
    }

    @Test func ignoresCommentsBeforeTheMovetext() {
        let games = PGNGame.all(in: "{Imported archive}\n[Event \"A\"] {between tags} [Result \"*\"]\n\n1. e4 *")
        #expect(games.count == 1)
        #expect(games[0].tags.event == "A")
        #expect(games[0].game.sanMoves == ["e4"])
    }

    @Test func readsCompactNumericAnnotations() {
        let games = PGNGame.all(in: "1. e4$1 e5$2 *")
        #expect(games[0].game.sanMoves == ["e4", "e5"])
    }

    @Test func ignoresLineCommentsInsideVariations() {
        let games = PGNGame.all(in: "1. e4 (1. d4 ; ignore ) here\n d5) e5 *")
        #expect(games[0].game.sanMoves == ["e4", "e5"])
    }

    @Test func skipsStrayClosingDelimiters() {
        let games = PGNGame.all(in: "1. e4 ] e5 } 2. Nf3 *")
        #expect(games[0].game.sanMoves == ["e4", "e5", "Nf3"])
    }

    @Test func rejectsAbsurdClockValues() {
        let games = PGNGame.all(in: "1. e4 {[%clk 9223372036854775807:00:00]} e5 {[%clk 0:99:00]} *")
        #expect(games[0].game.sanMoves == ["e4", "e5"])
        #expect(games[0].clocks.isEmpty)
    }

    @Test func startsFromSetupPosition() {
        let fen = "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"
        let text = """
        [SetUp "1"]
        [FEN "\(fen)"]

        1. O-O-O *
        """
        let games = PGNGame.all(in: text)
        #expect(games[0].game.start == GameState(fen: fen))
        #expect(games[0].game.sanMoves == ["O-O-O"])
    }

    @Test func keepsMovesBeforeAnIllegalOne() {
        let games = PGNGame.all(in: "1. e4 e5 2. Ke2 Ke7 3. Qxd8 1-0")
        #expect(games[0].game.sanMoves == ["e4", "e5", "Ke2", "Ke7"])
        #expect(games[0].result == .whiteWins)
    }

    @Test func unescapesTagValues() {
        let games = PGNGame.all(in: "[Event \"The \\\"Opera\\\" game\"]\n\n*")
        #expect(games[0].tags.event == "The \"Opera\" game")
    }

    @Test func usesResultTagWhenMovetextHasNone() {
        let games = PGNGame.all(in: "[Result \"0-1\"]\n\n1. e4")
        #expect(games[0].result == .blackWins)
    }
}
