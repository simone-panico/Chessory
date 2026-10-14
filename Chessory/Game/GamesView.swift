import SwiftData
import SwiftUI

struct GamesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedGame.date, order: .reverse) private var games: [SavedGame]

    var body: some View {
        NavigationStack {
            List {
                ForEach(games) { game in
                    NavigationLink(value: game) {
                        SavedGameRow(game: game)
                    }
                }
                .onDelete { offsets in
                    for index in offsets {
                        modelContext.delete(games[index])
                    }
                }
            }
            .overlay {
                if games.isEmpty {
                    ContentUnavailableView(
                        "No games yet",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Finished games will appear here.")
                    )
                }
            }
            .navigationTitle("Games")
            .navigationDestination(for: SavedGame.self) { game in
                GameDetailView(game: game)
            }
        }
    }
}

private struct SavedGameRow: View {
    let game: SavedGame

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(game.title)
                        .font(.headline)
                    if game.isImported {
                        Text("IMPORTED")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: .capsule)
                    }
                }
                Text(game.date, format: .dateTime.day().month().year().hour().minute())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                if let timeControl = game.timeControl {
                    Text(timeControl.label)
                }
                Text("^[\(game.moveCount) move](inflect: true)")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
    }
}

#Preview {
    GamesView()
        .modelContainer(for: SavedGame.self, inMemory: true)
}
