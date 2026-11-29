import ChessnutProtocol
import ChessRules
import SwiftUI

struct ReviewInfoPanel: View {
    private enum Page: String, CaseIterable {
        case graph, move, summary
    }

    let reviewer: GameReviewer?
    let review: GameReview?
    let current: Game.Ply?
    let classification: MoveClassification?
    let engineLine: EngineLine?
    let state: GameState
    let marker: Int
    let onSelect: (Int) -> Void
    @AppStorage(SettingsKey.reviewInfoPage) private var selectedPage = Page.graph

    private static let cardHeight: CGFloat = 58
    private static let pageHeight = cardHeight + 24

    var body: some View {
        if let reviewer {
            reviewingGraph(reviewer)
        } else {
            pager
        }
    }

    private func reviewingGraph(_ reviewer: GameReviewer) -> some View {
        EvaluationGraph(points: reviewer.evaluations, count: reviewer.total, cornerRadius: 18)
            .frame(height: Self.pageHeight)
            .overlay(alignment: .topLeading) {
                Text("Reviewing game")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.thinMaterial, in: .capsule)
                    .padding(10)
            }
            .padding(.horizontal)
    }

    private var pager: some View {
        let pages = review == nil ? [Page.move] : Page.allCases
        let selection = pages.contains(selectedPage) ? selectedPage : .move
        return VStack(spacing: 8) {
            TabView(selection: Binding { selection } set: { selectedPage = $0 }) {
                ForEach(pages, id: \.self) { page in
                    content(of: page)
                        .padding(.horizontal)
                        .tag(page)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: Self.pageHeight)
            if pages.count > 1 {
                PageIndicatorView(count: pages.count, selectedIndex: pages.firstIndex(of: selection) ?? 0)
            }
        }
    }

    @ViewBuilder
    private func content(of page: Page) -> some View {
        switch page {
        case .move:
            infoCard(moveTitle, badge: classification) {
                EngineLineView(line: engineLine, state: state)
            }
        case .graph:
            if let review {
                EvaluationGraph(
                    points: review.evaluations,
                    count: review.evaluations.count,
                    classifications: review.moves.map(\.classification),
                    marker: marker,
                    cornerRadius: 18,
                    onSelect: onSelect
                )
                .frame(height: Self.pageHeight)
            }
        case .summary:
            if let review {
                infoCard(review.opening ?? "Unknown opening", badge: review.opening == nil ? nil : .book) {
                    HStack(spacing: 16) {
                        accuracy(of: .white, in: review)
                        accuracy(of: .black, in: review)
                        Spacer(minLength: 0)
                        Text("Accuracy")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
    }

    private var moveTitle: String {
        guard let current else { return "Starting position" }
        return classification.map { "\(current.san) \($0.phrase)" } ?? current.san
    }

    private func accuracy(of side: PieceColor, in review: GameReview) -> some View {
        HStack(spacing: 6) {
            KingIcon(side: side)
            Text(review.accuracy(of: side).map { $0.formatted(GameReview.accuracyFormat) } ?? "")
                .font(.title3.weight(.semibold))
                .fontDesign(.rounded)
                .monospacedDigit()
        }
    }

    private func infoCard(_ title: String, badge: MoveClassification? = nil, @ViewBuilder detail: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if let badge {
                    MoveClassificationBadge(classification: badge)
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .frame(minHeight: 22)
            detail()
                .frame(minHeight: 28)
        }
        .frame(minHeight: Self.cardHeight)
        .padding(.vertical, 12)
        .card()
    }
}
