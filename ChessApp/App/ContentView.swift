import SwiftUI

struct ContentView: View {
    @Environment(BoardSession.self) private var session
    @State private var isShowingBoardSheet = false

    var body: some View {
        NavigationStack {
            Group {
                if let errorMessage = session.errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding()
                } else {
                    Color.clear
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ConnectionButton {
                        isShowingBoardSheet = true
                    }
                }
            }
            .sheet(isPresented: $isShowingBoardSheet) {
                BoardSheet()
            }
            .onChange(of: session.isConnected) { _, isConnected in
                if !isConnected {
                    isShowingBoardSheet = false
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(BoardSession())
}
