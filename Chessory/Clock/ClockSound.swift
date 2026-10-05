import AudioToolbox
import ChessnutProtocol
import Foundation

enum ClockSound: CaseIterable {
    case whiteSwitch
    case blackSwitch
    case pause
    case lowTime
    case timeEnded

    static func switching(_ side: PieceColor) -> ClockSound {
        side == .white ? .whiteSwitch : .blackSwitch
    }

    var fileName: String {
        switch self {
        case .whiteSwitch: "switch1.caf"
        case .blackSwitch: "switch2.caf"
        case .pause: "pause.wav"
        case .lowTime: "lowTime.wav"
        case .timeEnded: "timeEnded.wav"
        }
    }
}

@MainActor
final class ClockSoundPlayer {
    private let sounds: [ClockSound: SystemSoundID]

    init() {
        sounds = Dictionary(uniqueKeysWithValues: ClockSound.allCases.compactMap { sound in
            guard let url = Bundle.main.url(forResource: sound.fileName, withExtension: nil) else { return nil }
            var id: SystemSoundID = 0
            guard AudioServicesCreateSystemSoundID(url as CFURL, &id) == noErr else { return nil }
            return (sound, id)
        })
    }

    func play(_ sound: ClockSound) {
        guard let id = sounds[sound] else { return }
        AudioServicesPlaySystemSound(id)
    }
}
