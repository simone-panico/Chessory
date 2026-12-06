# Chessory

Chessory turns a Chessnut electronic chessboard into a complete companion for over the board chess on iPhone and iPad. Play on a real board with a smart chess clock, keep every game, review it with Stockfish and follow your friends' games live.

<p align="center">
  <img src="AppStoreScreenshots/iPhone%206.9%20inch/02%20Play%20on%20a%20real%20board.png" width="200" alt="Play on a real board">
  <img src="AppStoreScreenshots/iPhone%206.9%20inch/01%20Every%20move%2C%20rated.png" width="200" alt="Every move, rated">
  <img src="AppStoreScreenshots/iPhone%206.9%20inch/03%20See%20how%20you%20played.png" width="200" alt="See how you played">
  <img src="AppStoreScreenshots/iPhone%206.9%20inch/04%20Watch%20friends%20play%20live.png" width="200" alt="Watch friends play live">
</p>

## Features

* **Play on a real board.** Chessory connects to your Chessnut board over Bluetooth and records every move as you play. The clock only switches when the board matches the game, so no move gets lost.
* **Chess clock.** Common time controls or your own with Fischer increment, a low time warning and five click sounds. If you like, the clock switches by itself after each move.
* **Game history.** Every game is saved and synced through iCloud. You can also import games from PGN.
* **Game review.** Stockfish runs on your device and shows the best move, an evaluation bar and graph, accuracy for both players and a classification for every move, from Brilliant to Blunder.
* **Friends.** Sign in with Game Center to see your friends' games and watch them live, engine evaluation included.

## Requirements

* iPhone or iPad with iOS 27
* A Chessnut electronic chessboard to play games
* Game Center for friends and live games (optional)

## Building from source

You need Xcode 27 on a Mac with Apple silicon.

```bash
git clone --recurse-submodules https://github.com/simone-panico/Chessory.git
cd Chessory
Packages/StockfishEngine/download-net.sh
open Chessory.xcodeproj
```

The script downloads Stockfish's neural network (about 100 MB), which is not stored in the repository.

To run the app on your own device, pick your team under Signing & Capabilities and change the bundle identifier. Game Center and iCloud need your own App Store Connect record and iCloud container. In the simulator, the wand menu on the Play screen stands in for a board, so you can try everything without one.

## Project structure

| Path | Contents |
|---|---|
| `Chessory/` | The SwiftUI app |
| `Packages/ChessRules/` | Chess rules, FEN, SAN and PGN, written from scratch and tested with perft |
| `Packages/StockfishEngine/` | Stockfish compiled from source, with a small Swift API |

The board connection lives in its own package, [ChessnutKit](https://github.com/simone-panico/ChessnutKit).

## Privacy

Chessory has no ads, no analytics and no server of its own. See [PRIVACY.md](PRIVACY.md) for what is shared with your Game Center friends.

## License

Chessory is free software, licensed under the [GNU General Public License v3.0 or later](LICENSE). The name "Chessory" and the app icon are not covered by this license.

It builds on [Stockfish](https://stockfishchess.org) (GPLv3), the cburnett chess pieces (BSD 3 Clause), clock sounds from the [Chess.com iOS chess clock](https://github.com/ChessCom/ios-chessclock) (MPL 2.0) and opening names from [lichess](https://github.com/lichess-org/chess-openings) (CC0). The full list is in the app under Settings > Acknowledgements.
