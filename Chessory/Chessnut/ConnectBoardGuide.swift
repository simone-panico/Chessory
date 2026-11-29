import SwiftUI

struct ConnectBoardGuide: View {
    @Environment(BoardSession.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    private var isLastPage: Bool {
        page == GuideStep.allCases.count - 1
    }

    private var buttonTitle: LocalizedStringKey {
        if !isLastPage {
            return "Next"
        }
        return session.isConnected ? "Done" : "Connect board"
    }

    var body: some View {
        VStack(spacing: 20) {
            TabView(selection: $page) {
                ForEach(GuideStep.allCases) { step in
                    GuideStepView(step: step)
                        .tag(step.rawValue)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            PageIndicatorView(count: GuideStep.allCases.count, selectedIndex: page)
            Button(action: advance) {
                Text(buttonTitle)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.extraLarge)
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 12)
        .presentationDragIndicator(.visible)
    }

    private func advance() {
        guard isLastPage else {
            withAnimation {
                page += 1
            }
            return
        }
        dismiss()
        session.connect()
    }
}

private enum GuideStep: Int, CaseIterable, Identifiable {
    case powerOn, connect, bluetooth, pieces, start

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .powerOn: "Turn on your board"
        case .connect: "Tap Connect board"
        case .bluetooth: "Allow Bluetooth"
        case .pieces: "Set up the pieces"
        case .start: "Start the game"
        }
    }

    var message: LocalizedStringKey {
        switch self {
        case .powerOn: "Switch on your Chessnut board and keep it close. If the Chessnut app is connected to it, close that app first, because the board talks to one app at a time."
        case .connect: "On the Play screen, tap Connect board above Start game. Chessory finds your board by itself."
        case .bluetooth: "The first time, iOS asks if Chessory may use Bluetooth. Tap Allow, otherwise Chessory can't find your board."
        case .pieces: "Put all pieces on their starting squares. Once the status turns green and says Board ready, you're set."
        case .start: "Tap Start game. Black taps their half of the clock to start White's time, and every move you play on the board is recorded."
        }
    }
}

private struct GuideStepView: View {
    let step: GuideStep

    var body: some View {
        VStack(spacing: 32) {
            illustration
                .frame(height: 300)
            VStack(spacing: 10) {
                Text(step.title)
                    .font(.title2.bold())
                Text(step.message)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 32)
            Spacer(minLength: 0)
        }
        .padding(.top, 48)
    }

    @ViewBuilder
    private var illustration: some View {
        switch step {
        case .powerOn: PowerOnIllustration()
        case .connect: ConnectIllustration()
        case .bluetooth: BluetoothIllustration()
        case .pieces: PiecesIllustration()
        case .start: ClockIllustration()
        }
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            ConnectBoardGuide()
        }
        .environment(BoardSession())
}
