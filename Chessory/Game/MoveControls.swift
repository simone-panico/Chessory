import ChessRules
import SwiftUI

struct MoveControls: View {
    let plies: [Game.Ply]
    @Binding var ply: Int
    var classifications: [MoveClassification?] = []
    var branch: Int?

    private var badgeCount: Int {
        classifications.count { $0?.isNotable == true }
    }

    var body: some View {
        HStack(spacing: 6) {
            step("Previous move", systemImage: "chevron.backward", to: ply - 1, onHold: 0)
            moveStrip
            step("Next move", systemImage: "chevron.forward", to: ply + 1, onHold: plies.count)
        }
    }

    private var moveStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 2) {
                    ForEach(plies.indices, id: \.self) { index in
                        moveChip(index)
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            .mask {
                HStack(spacing: 0) {
                    LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 16)
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 16)
                }
            }
            .onChange(of: ply, initial: true) {
                scrollToCurrentMove(proxy)
            }
            .onChange(of: badgeCount) {
                scrollToCurrentMove(proxy)
            }
            .onChange(of: plies.count) {
                scrollToCurrentMove(proxy)
            }
        }
    }

    private func scrollToCurrentMove(_ proxy: ScrollViewProxy) {
        withAnimation(.snappy) {
            proxy.scrollTo(max(ply, 1), anchor: ply == 0 ? .leading : .center)
        }
    }

    private func moveChip(_ index: Int) -> some View {
        let isCurrent = index + 1 == ply
        let isExplored = branch.map { index >= $0 } ?? false
        let classification = classifications.indices.contains(index) ? classifications[index] : nil
        let number = index.isMultiple(of: 2) ? "\(index / 2 + 1). " : ""
        return Button {
            ply = index + 1
        } label: {
            HStack(spacing: 4) {
                if let classification, classification.isNotable {
                    MoveClassificationBadge(classification: classification, size: 16)
                }
                Text(number + plies[index].san)
                    .font(.subheadline.weight(isCurrent ? .bold : .medium))
                    .monospacedDigit()
            }
            .foregroundStyle(isExplored ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(isCurrent ? Color.accentColor.opacity(0.15) : .clear, in: .rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .id(index + 1)
    }

    private func step(_ title: String, systemImage: String, to target: Int, onHold end: Int) -> some View {
        Button {
            ply = target
        } label: {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .fontWeight(.semibold)
                .frame(width: 18, height: 18)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .simultaneousGesture(LongPressGesture().onEnded { _ in ply = end })
        .disabled(!(0...plies.count).contains(target) || target == ply)
    }
}
