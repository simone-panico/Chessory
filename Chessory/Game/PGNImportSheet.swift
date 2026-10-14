import ChessRules
import SwiftData
import SwiftUI

struct PGNImportSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var games: [SavedGame]
    @State private var text = ""
    @State private var hasFailed = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 8) {
                TextEditor(text: $text)
                    .font(.body.monospaced())
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(8)
                    .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 12))
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("Paste a PGN")
                                .foregroundStyle(.tertiary)
                                .padding(16)
                        }
                    }
                if hasFailed {
                    Text("No game found in this PGN.")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding()
            .navigationTitle("Import PGN")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        importGames()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onChange(of: text) { _, _ in
                hasFailed = false
            }
        }
        .presentationDetents([.medium])
    }

    private func importGames() {
        var existing = Set(games.map(\.pgn))
        let pgn = text.replacing(/[“”„]/, with: "\"").replacing(/[–—]/, with: "-")
        let imported = PGNGame.all(in: pgn)
            .filter { $0.game.start == .initial }
            .map(SavedGame.init)
            .filter { existing.insert($0.pgn).inserted }
        guard !imported.isEmpty else {
            hasFailed = true
            return
        }
        for game in imported {
            modelContext.insert(game)
        }
        dismiss()
    }
}

#Preview {
    PGNImportSheet()
        .modelContainer(for: SavedGame.self, inMemory: true)
}
