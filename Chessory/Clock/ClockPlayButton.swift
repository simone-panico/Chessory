import SwiftUI

struct ClockPlayButton: View {
    @Environment(GameRecorder.self) private var recorder
    let onRefused: (GameRecorder.PressBlock) -> Void

    var body: some View {
        switch recorder.clock.phase {
        case .idle:
            Button("Start", systemImage: "play.fill") {
                if let block = recorder.startClock() {
                    onRefused(block)
                }
            }
        case .running:
            Button("Pause", systemImage: "pause.fill") {
                recorder.pauseClock()
            }
        case .paused where recorder.isOver:
            Label("Game over", systemImage: "flag.checkered")
        case .paused:
            Button("Resume", systemImage: "play.fill") {
                recorder.clock.resume()
            }
        case .flagged:
            Label("Flag fell", systemImage: "flag.fill")
                .foregroundStyle(.red)
        }
    }
}
