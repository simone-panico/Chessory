import ChessRules
import SwiftUI

extension View {
    func clockEffects() -> some View {
        modifier(ClockEffects())
    }
}

private struct ClockEffects: ViewModifier {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @Environment(ClockSoundPlayer.self) private var sounds
    @AppStorage(SettingsKey.clickSound) private var clickSound = ClickSound.tactile

    func body(content: Content) -> some View {
        content
            .onChange(of: recorder.clock.switchCount) {
                if case .running(let side) = recorder.clock.phase {
                    sounds.play(.switching(side.opponent, clickSound))
                }
            }
            .onChange(of: recorder.clock.phase) { _, phase in
                switch phase {
                case .paused:
                    sounds.play(.pause)
                case .flagged:
                    sounds.play(.timeEnded)
                    Task {
                        await session.beep()
                    }
                default:
                    break
                }
            }
            .onChange(of: recorder.clock.lowTimeWarning) { _, side in
                if side != nil {
                    sounds.play(.lowTime)
                }
            }
            .onChange(of: recorder.clock.isRunning, initial: true) { _, isRunning in
                UIApplication.shared.isIdleTimerDisabled = isRunning
            }
    }
}
