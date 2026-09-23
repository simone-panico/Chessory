import ChessRules
import SwiftUI

struct MoveList: View {
    let moves: [String]
    let result: GameResult

    var body: some View {
        List {
            ForEach(Array(stride(from: 0, to: moves.count, by: 2)), id: \.self) { index in
                HStack {
                    Text("\(index / 2 + 1).")
                        .foregroundStyle(.secondary)
                        .frame(width: 44, alignment: .trailing)
                    Text(moves[index])
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(index + 1 < moves.count ? moves[index + 1] : "")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .monospacedDigit()
            }
            if result != .ongoing {
                Text(result.rawValue)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

#Preview {
    MoveList(moves: ["e4", "e5", "Nf3", "Nc6", "Bc4", "Nf6", "O-O"], result: .ongoing)
}
