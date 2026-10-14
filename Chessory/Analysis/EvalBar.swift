import ChessRules
import StockfishEngine
import SwiftUI

struct EvalBar: View {
    static let height: CGFloat = 24

    let score: Evaluation.Score?
    let state: GameState
    @State private var lastScore: Evaluation.Score?

    private var shownScore: Evaluation.Score? {
        score ?? lastScore
    }

    private var advantage: Double {
        switch state.result {
        case .whiteWins: 1
        case .blackWins: -1
        case .draw: 0
        case .ongoing: shownScore?.winChance ?? 0
        }
    }

    private var label: String? {
        state.result == .ongoing ? shownScore?.text : state.result.rawValue
    }

    var body: some View {
        GeometryReader { proxy in
            Color.white
                .frame(width: proxy.size.width * (1 + advantage) / 2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.evalBlack, ignoresSafeAreaEdges: [])
        .overlay(alignment: advantage >= 0 ? .leading : .trailing) {
            if let label {
                Text(label)
                    .font(.caption.bold())
                    .monospacedDigit()
                    .foregroundStyle(advantage >= 0 ? Color.evalBlack : .white)
                    .padding(.horizontal, 8)
            }
        }
        .frame(height: Self.height)
        .animation(.easeInOut(duration: 0.3), value: advantage)
        .onChange(of: score, initial: true) { _, score in
            if let score {
                lastScore = score
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Evaluation")
        .accessibilityValue(label ?? "")
    }
}

extension Color {
    static let evalBlack = Color(white: 0.2)
}
