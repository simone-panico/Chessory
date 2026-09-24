import AVFoundation
import ChessnutProtocol

enum ClockSound: CaseIterable {
    case whiteSwitch
    case blackSwitch
    case pause
    case timeEnded

    static func switching(_ side: PieceColor) -> ClockSound {
        side == .white ? .whiteSwitch : .blackSwitch
    }

    var fileName: String {
        switch self {
        case .whiteSwitch: "switch1.mp3"
        case .blackSwitch: "switch2.mp3"
        case .pause: "pause.wav"
        case .timeEnded: "timeEnded.wav"
        }
    }
}

@MainActor
final class ClockSoundPlayer {
    private let players: [ClockSound: AVAudioPlayer]

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        players = Dictionary(uniqueKeysWithValues: ClockSound.allCases.compactMap { sound in
            guard let url = Bundle.main.url(forResource: sound.fileName, withExtension: nil),
                  let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
            player.prepareToPlay()
            return (sound, player)
        })
    }

    func play(_ sound: ClockSound) {
        guard let player = players[sound] else { return }
        player.currentTime = 0
        player.play()
    }
}
