import ChessRules
import SwiftUI

struct MoveList: View {
    let moves: [String]
    var clocks: [Duration] = []
    let result: GameResult
    var selection: Binding<Int>?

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
            .onChange(of: selection?.wrappedValue ?? moves.count, initial: true) { _, ply in
                withAnimation {
                    proxy.scrollTo(max(ply - 1, 0) / 2 * 2)
                }
            }
        }
    }

    @ViewBuilder
    private func ply(_ index: Int) -> some View {
        let content = VStack(alignment: .leading, spacing: 2) {
            Text(index < moves.count ? moves[index] : "")
            if index < clocks.count {
                Text(clocks[index].clockText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background {
            if selection?.wrappedValue == index + 1 {
                RoundedRectangle(cornerRadius: 6)
                    .fill(.tint.opacity(0.2))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)

        if let selection, index < moves.count {
            Button {
                selection.wrappedValue = index + 1
            } label: {
                content.contentShape(.rect)
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }
}

#Preview {
    @Previewable @State var ply = 3
    MoveList(
        moves: ["e4", "e5", "Nf3", "Nc6", "Bc4", "Nf6", "O-O"],
        clocks: [.seconds(298), .seconds(296), .seconds(290), .seconds(281)],
        result: .ongoing,
        selection: $ply
    )
}
