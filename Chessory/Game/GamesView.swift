import ChessRules
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct GamesView: View {
    let canImport: Bool
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedGame.date, order: .reverse) private var games: [SavedGame]
    @State private var isImporting = false
    @State private var isShowingImportResult = false
    @State private var importedCount = 0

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
            .toolbar {
                if canImport {
                    Button("Import games", systemImage: "square.and.arrow.down") {
                        isImporting = true
                    }
                }
            }
            .fileImporter(isPresented: $isImporting, allowedContentTypes: [.pgn, .plainText], allowsMultipleSelection: true) { result in
                guard case .success(let urls) = result else { return }
                importedCount = urls.reduce(0) { $0 + importGames(from: $1) }
                isShowingImportResult = true
            }
            .alert(importResultTitle, isPresented: $isShowingImportResult) {}
        }
    }

    private var importResultTitle: String {
        importedCount == 1 ? "Imported 1 game" : "Imported \(importedCount) games"
    }

    private func importGames(from url: URL) -> Int {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer {
            if isScoped { url.stopAccessingSecurityScopedResource() }
        }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return 0 }
        let existing = Set(games.map(\.pgn))
        let imported = PGNGame.all(in: text).map(SavedGame.init).filter { !existing.contains($0.pgn) }
        for game in imported {
            modelContext.insert(game)
        }
        return imported.count
    }
}

extension UTType {
    nonisolated static let pgn = UTType(filenameExtension: "pgn") ?? .plainText
}

private struct SavedGameRow: View {
    let game: SavedGame

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(game.title)
                    .font(.headline)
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
    GamesView(canImport: true)
        .modelContainer(for: SavedGame.self, inMemory: true)
}
