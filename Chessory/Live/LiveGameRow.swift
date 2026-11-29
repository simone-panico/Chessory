import SwiftUI

struct LiveGameRow: View {
    let snapshot: LiveSnapshot

    var body: some View {
        let players = snapshot.players
        HStack(spacing: 10) {
            if !players.isEmpty {
                PlayerPairAvatars(players: players)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(snapshot.title)
                    .font(.headline)
                    .lineLimit(1)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            LiveBadge()
        }
    }

    private var detail: String {
        ["Move \(snapshot.moveNumber)", snapshot.timeControl?.label].compactMap { $0 }.joined(separator: " · ")
    }
}

struct LiveBadge: View {
    var body: some View {
        Text("LIVE")
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.red, in: .capsule)
    }
}
