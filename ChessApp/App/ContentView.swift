import SwiftUI

struct ContentView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder

    var body: some View {
        TabView {
            Tab("Play", systemImage: "checkerboard.rectangle") {
                PlayView()
            }
            Tab("Games", systemImage: "clock.arrow.circlepath") {
                GamesView()
            }
        }
        .onChange(of: session.position) { _, position in
            if let position {
                recorder.observe(position)
            }
        }
        .onChange(of: recorder.clock.flagged) { _, flagged in
            if flagged != nil {
                Task {
                    await session.beep()
                }
            }
        }
        .onChange(of: recorder.clock.isRunning, initial: true) { _, isRunning in
            UIApplication.shared.isIdleTimerDisabled = isRunning
        }
    }
}

#Preview {
    ContentView()
        .environment(BoardSession())
        .environment(GameRecorder())
}
