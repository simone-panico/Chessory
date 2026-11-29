import ChessRules
import SwiftUI

struct MoveList: View {
    let moves: [String]
    var clocks: [Duration] = []
    let result: GameResult
    var classifications: [MoveClassification?] = []
    var current: Int?
    var branch: Int?
    var onSelect: ((Int) -> Void)?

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
            .onChange(of: current) { _, current in
                guard let current, current > 0 else { return }
                withAnimation {
                    proxy.scrollTo((current - 1) / 2 * 2)
                }
            }
        }
    }

    @ViewBuilder
    private func ply(_ index: Int) -> some View {
        if let onSelect, index < moves.count {
            Button {
                onSelect(index + 1)
            } label: {
                plyLabel(index)
                    .contentShape(.hoverEffect, .rect(cornerRadius: 8))
                    .hoverEffect(.highlight)
            }
            .buttonStyle(.plain)
        } else {
            plyLabel(index)
        }
    }

    private func plyLabel(_ index: Int) -> some View {
        let isCurrent = current == index + 1
        let isExplored = branch.map { index >= $0 } ?? false
        let classification = classifications.indices.contains(index) ? classifications[index] : nil
        return HStack(spacing: 4) {
            if let classification, classification.isNotable {
                MoveClassificationBadge(classification: classification, size: 16)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(index < moves.count ? moves[index] : "")
                    .fontWeight(isCurrent ? .bold : nil)
                if index < clocks.count {
                    Text(clocks[index].clockText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .foregroundStyle(isExplored ? HierarchicalShapeStyle.secondary : .primary)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isCurrent ? Color.accentColor.opacity(0.15) : .clear, in: .rect(cornerRadius: 8))
        .contentShape(.rect)
    }
}

#Preview {
    MoveList(
        moves: ["e4", "e5", "Nf3", "Nc6", "Bc4", "Nf6", "O-O"],
        clocks: [.seconds(298), .seconds(296), .seconds(290), .seconds(281)],
        result: .ongoing
    )
}
