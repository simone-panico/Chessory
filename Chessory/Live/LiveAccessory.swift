import SwiftUI

struct LiveAccessory: View {
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    let games: [LiveSnapshot]
    let open: (LiveSnapshot) -> Void

    private let maxWidth: CGFloat = 520

    var body: some View {
        if let game = games.first {
            Button {
                open(game)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .foregroundStyle(.red)
                        .symbolEffect(.variableColor.iterative.reversing)
                    if placement == .inline {
                        Text(game.title)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(game.title)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                            Text(detail(of: game))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                                .lineLimit(1)
                        }
                        Spacer(minLength: 8)
                        LiveBadge()
                    }
                }
                .padding(.horizontal, 16)
                .frame(maxWidth: maxWidth, maxHeight: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private func detail(of game: LiveSnapshot) -> String {
        [game.lastMove ?? "Game started", games.count > 1 ? "+\(games.count - 1) live" : nil]
            .compactMap { $0 }
            .joined(separator: " · ")
    }
}
