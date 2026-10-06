import ChessRules
import SwiftUI

struct EngineLineView: View {
    let line: EngineLine?
    let state: GameState

    var body: some View {
        HStack(spacing: 10) {
            if let line {
                Text(line.plies[0].san)
                    .fontWeight(.bold)
                    .foregroundStyle(.black)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.arrow, in: .capsule)
                Text(line.plies.dropFirst().map(\.san).joined(separator: " "))
                    .lineLimit(1)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Text("Depth \(line.depth)")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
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
        .font(.subheadline)
        .monospacedDigit()
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
