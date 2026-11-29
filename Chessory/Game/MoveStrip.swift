import ChessRules
import SwiftUI

struct MoveStrip: View {
    let line: Game
    let classifications: [MoveClassification?]
    let reviewed: Int
    let isReviewed: Bool
    @Binding var ply: Int

    var body: some View {
        HStack(spacing: 6) {
            step("Previous move", systemImage: "chevron.backward", to: ply - 1, onHold: 0)
            chips
            step("Next move", systemImage: "chevron.forward", to: ply + 1, onHold: line.plies.count)
        }
    }

    private var chips: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 2) {
                    ForEach(line.plies.indices, id: \.self) { index in
                        chip(line.plies[index], index: index)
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
            .onChange(of: ply, initial: true) { _, _ in
                scrollToCurrentMove(proxy)
            }
            .onChange(of: isReviewed) { _, _ in
                scrollToCurrentMove(proxy)
            }
            .onChange(of: line.plies.count) { _, _ in
                scrollToCurrentMove(proxy)
            }
        }
    }

    private func scrollToCurrentMove(_ proxy: ScrollViewProxy) {
        withAnimation(.snappy) {
            proxy.scrollTo(max(ply, 1), anchor: ply == 0 ? .leading : .center)
        }
    }

    private func chip(_ move: Game.Ply, index: Int) -> some View {
        let isCurrent = index + 1 == ply
        let number = index.isMultiple(of: 2) ? "\(index / 2 + 1). " : ""
        return Button {
            ply = index + 1
        } label: {
            HStack(spacing: 4) {
                if let classification = classifications[index], classification.isNotable {
                    MoveClassificationBadge(classification: classification, size: 16)
                }
                Text(number + move.san)
                    .font(.subheadline.weight(isCurrent ? .bold : .medium))
                    .monospacedDigit()
            }
            .foregroundStyle(index >= reviewed ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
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
        .disabled(!(0...line.plies.count).contains(target) || target == ply)
    }
}
