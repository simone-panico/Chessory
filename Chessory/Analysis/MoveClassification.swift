import SwiftUI

nonisolated enum MoveClassification: String, Codable, CaseIterable {
    case brilliant, great, best, excellent, good, book, forced, inaccuracy, mistake, miss, blunder

    var title: String {
        switch self {
        case .brilliant: "Brilliant"
        case .great: "Great"
        case .best: "Best"
        case .excellent: "Excellent"
        case .good: "Good"
        case .book: "Book"
        case .forced: "Forced"
        case .inaccuracy: "Inaccuracy"
        case .mistake: "Mistake"
        case .miss: "Miss"
        case .blunder: "Blunder"
        }
    }

    var isNotable: Bool {
        switch self {
        case .brilliant, .great, .book, .inaccuracy, .mistake, .miss, .blunder: true
        case .best, .excellent, .good, .forced: false
        }
    }

    var phrase: String {
        switch self {
        case .brilliant: "is brilliant"
        case .great: "is a great move"
        case .best: "is best"
        case .excellent: "is excellent"
        case .good: "is good"
        case .book: "is a book move"
        case .forced: "is forced"
        case .inaccuracy: "is an inaccuracy"
        case .mistake: "is a mistake"
        case .miss: "is a miss"
        case .blunder: "is a blunder"
        }
    }

    var color: Color {
        switch self {
        case .brilliant: Color(red: 0.15, green: 0.76, blue: 0.64)
        case .great: Color(red: 0.45, green: 0.61, blue: 0.75)
        case .best, .excellent: Color(red: 0.51, green: 0.71, blue: 0.30)
        case .good: Color(red: 0.59, green: 0.69, blue: 0.55)
        case .book: Color(red: 0.66, green: 0.53, blue: 0.40)
        case .forced: Color(.systemGray)
        case .inaccuracy: Color(red: 0.97, green: 0.78, blue: 0.19)
        case .mistake: Color(red: 1.00, green: 0.64, blue: 0.35)
        case .miss: Color(red: 1.00, green: 0.47, blue: 0.41)
        case .blunder: Color(red: 0.98, green: 0.25, blue: 0.18)
        }
    }
}

struct MoveClassificationBadge: View {
    let classification: MoveClassification
    var size: CGFloat = 22

    var body: some View {
        Group {
            switch classification {
            case .brilliant: Text("!!")
            case .great: Text("!")
            case .best: Image(systemName: "star.fill")
            case .excellent: Image(systemName: "hand.thumbsup.fill")
            case .good: Image(systemName: "checkmark")
            case .book: Image(systemName: "book.closed.fill")
            case .forced: Image(systemName: "arrow.right")
            case .inaccuracy: Text("?!")
            case .mistake: Text("?")
            case .miss: Image(systemName: "xmark")
            case .blunder: Text("??")
            }
        }
        .font(.system(size: size * 0.55, weight: .heavy, design: .rounded))
        .foregroundStyle(.white)
        .frame(width: size, height: size)
        .background(classification.color, in: .circle)
    }
}
