import ChessnutProtocol
import ChessRules
import SwiftUI

struct GameReportView: View {
    let review: GameReview
    var players = GamePlayers()
    var winner: PieceColor?
    let onSelect: (Int) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                EvaluationGraph(points: review.evaluations, count: review.evaluations.count)
                    .frame(height: 96)
                List {
                    Section {
                        HStack(spacing: 12) {
                            accuracy(of: .white)
                            accuracy(of: .black)
                        }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                    }
                    if let opening = review.opening {
                        Section("Opening") {
                            Text(opening)
                        }
                    }
                    Section {
                        ForEach(MoveClassification.allCases, id: \.self) { classification in
                            HStack(spacing: 12) {
                                Text(classification.title)
                                    .font(.headline)
                                Spacer()
                                count(of: classification, by: .white)
                                MoveClassificationBadge(classification: classification, size: 28)
                                count(of: classification, by: .black)
                            }
                            .padding(.vertical, 2)
                            .listRowSeparator(.hidden)
                        }
                    } header: {
                        HStack(spacing: 12) {
                            Text("Moves")
                            Spacer()
                            king(.white)
                            Color.clear
                                .frame(width: 28)
                            king(.black)
                        }
                    }
                }
            }
            .navigationTitle("Game report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Done", role: .close) {
                    dismiss()
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func accuracy(of side: PieceColor) -> some View {
        VStack(spacing: 4) {
            Text(review.accuracy(of: side).map { $0.formatted(GameReview.accuracyFormat) } ?? "")
                .font(.largeTitle.weight(.semibold))
                .fontDesign(.rounded)
                .monospacedDigit()
            Label {
                Text(players.name(of: side))
                    .lineLimit(1)
            } icon: {
                icon(side, isWinner: side == winner)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
    }

    private func king(_ side: PieceColor) -> some View {
        icon(side)
            .frame(width: 44)
    }

    @ViewBuilder
    private func icon(_ side: PieceColor, isWinner: Bool = false) -> some View {
        if players.isEmpty {
            Image(Piece(color: side, kind: .king).assetName)
                .resizable()
                .frame(width: 22, height: 22)
        } else {
            PlayerAvatar(player: players[side], size: 22, side: side, isWinner: isWinner)
        }
    }

    private func count(of classification: MoveClassification, by side: PieceColor) -> some View {
        Button {
            if let ply = review.firstPly(of: classification, by: side) {
                onSelect(ply)
                dismiss()
            }
        } label: {
            Text(review.count(of: classification, by: side), format: .number)
                .font(.title3.weight(.bold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(classification.color)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(review.count(of: classification, by: side) == 0)
    }
}
