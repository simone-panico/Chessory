import ChessRules
import StockfishEngine
import SwiftUI

struct EngineLineView: View {
    let line: EngineLine?
    let state: GameState

    var body: some View {
        HStack(spacing: 12) {
            if let line {
                Text(line.score.text)
                    .font(.headline)
                    .frame(minWidth: 56, alignment: .leading)
                Text("\(Text(line.plies[0].san).bold()) \(line.plies.dropFirst().map(\.san).joined(separator: " "))")
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text("Depth \(line.depth)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if state.isCheckmate {
                Text("Checkmate")
            } else if state.isStalemate {
                Text("Stalemate")
            } else {
                ProgressView()
                Text("Analyzing")
                    .foregroundStyle(.secondary)
            }
        }
        .monospacedDigit()
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .padding(.horizontal)
        .accessibilityElement(children: .combine)
    }
}
