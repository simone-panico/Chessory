import ChessRules
import SwiftUI

struct MoveList: View {
    let moves: [String]
    var clocks: [Duration] = []
    let result: GameResult

    var body: some View {
        ScrollViewReader { proxy in
            List {
                ForEach(Array(stride(from: 0, to: moves.count, by: 2)), id: \.self) { index in
                    HStack {
                        Text("\(index / 2 + 1).")
                            .foregroundStyle(.secondary)
                            .frame(width: 44, alignment: .trailing)
                        ply(index)
                        ply(index + 1)
                    }
                    .monospacedDigit()
                }
                if result != .ongoing {
                    Text(result.rawValue)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
            }
            .onChange(of: moves.count, initial: true) { _, count in
                withAnimation {
                    proxy.scrollTo(max(count - 1, 0) / 2 * 2)
                }
            }
        }
    }

    private func ply(_ index: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(index < moves.count ? moves[index] : "")
            if index < clocks.count {
                Text(clocks[index].clockText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    MoveList(
        moves: ["e4", "e5", "Nf3", "Nc6", "Bc4", "Nf6", "O-O"],
        clocks: [.seconds(298), .seconds(296), .seconds(290), .seconds(281)],
        result: .ongoing
    )
}
