import AudioToolbox
import ChessnutProtocol
import SwiftUI

enum ClickSound: String, CaseIterable, Identifiable {
    case tactile, crisp, mechanical, soft, classic

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .tactile: "Tactile"
        case .crisp: "Crisp"
        case .mechanical: "Mechanical"
        case .soft: "Soft"
        case .classic: "Classic"
        }
    }
}

enum ClockSound {
    case switching(PieceColor, ClickSound)
    case pause
    case lowTime
    case timeEnded

    static var allCases: [ClockSound] {
        ClickSound.allCases.flatMap { [.switching(.white, $0), .switching(.black, $0)] } + [.pause, .lowTime, .timeEnded]
    }

    var fileName: String {
        switch self {
        case .switching(let side, let click): "\(click.rawValue)\(side == .white ? "White" : "Black").caf"
        case .pause: "pause.wav"
        case .lowTime: "lowTime.wav"
        case .timeEnded: "timeEnded.wav"
        }
    }
}

@MainActor
@Observable
final class ClockSoundPlayer {
    @ObservationIgnored private let sounds: [String: SystemSoundID]

    init() {
        sounds = Dictionary(uniqueKeysWithValues: ClockSound.allCases.compactMap { sound in
            guard let url = Bundle.main.url(forResource: sound.fileName, withExtension: nil) else { return nil }
            var id: SystemSoundID = 0
            guard AudioServicesCreateSystemSoundID(url as CFURL, &id) == noErr else { return nil }
            return (sound.fileName, id)
        })
    }

    func play(_ sound: ClockSound) {
        guard let id = sounds[sound.fileName] else { return }
        AudioServicesPlaySystemSound(id)
    }
}
