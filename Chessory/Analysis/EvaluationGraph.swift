import SwiftUI

struct EvaluationGraph: View {
    let points: [Double]
    let count: Int
    var classifications: [MoveClassification?] = []
    var marker: Int?
    var cornerRadius: CGFloat = 0
    var onSelect: ((Int) -> Void)?
    @State private var scrubLocation: CGPoint?

    private static let dotRadius: CGFloat = 4
    private static let inset: CGFloat = 8
    private static let overhang: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.evalBlack))
                if points.count > 1, count > 1 {
                    var area = Path()
                    area.move(to: CGPoint(x: 0, y: size.height))
                    for index in points.indices {
                        area.addLine(to: point(index, in: size))
                    }
                    area.addLine(to: CGPoint(x: point(points.count - 1, in: size).x, y: size.height))
                    area.closeSubpath()
                    context.fill(area, with: .color(.white))
                }
                var midline = Path()
                midline.move(to: CGPoint(x: 0, y: size.height / 2))
                midline.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                context.stroke(midline, with: .color(.gray.opacity(0.6)), lineWidth: 1)
                if let marker {
                    let markerX = markerX(marker, in: size)
                    var line = Path()
                    line.move(to: CGPoint(x: markerX, y: 0))
                    line.addLine(to: CGPoint(x: markerX, y: size.height))
                    context.stroke(line, with: .color(.accentColor), lineWidth: 2)
                }
            }
            .clipShape(.rect(cornerRadius: cornerRadius))
            .overlay {
                Canvas { context, _ in
                    context.translateBy(x: Self.overhang, y: Self.overhang)
                    let size = proxy.size
                    let radius = Self.dotRadius
                    for (index, classification) in classifications.enumerated() {
                        guard let classification, classification.isNotable, classification != .book, points.indices.contains(index + 1) else { continue }
                        let center = point(index + 1, in: size)
                        let dot = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                        context.fill(Path(ellipseIn: dot), with: .color(classification.color))
                    }
                    if scrubLocation != nil, let marker, points.indices.contains(marker) {
                        let center = CGPoint(x: markerX(marker, in: size), y: point(marker, in: size).y)
                        let knob = Path(ellipseIn: CGRect(x: center.x - 6, y: center.y - 6, width: 12, height: 12))
                        context.fill(knob, with: .color(.white))
                        context.stroke(knob, with: .color(.accentColor), lineWidth: 3)
                    }
                }
                .padding(-Self.overhang)
                .allowsHitTesting(false)
            }
            .contentShape(.rect)
            #if os(iOS)
            .onTapGesture { location in
                select(at: location.x, width: proxy.size.width)
            }
            .gesture(ScrubGesture { scrubLocation = $0 })
            #endif
            .onChange(of: scrubLocation) { _, location in
                if let location {
                    select(at: location.x, width: proxy.size.width)
                }
            }
        }
    }

    private func point(_ index: Int, in size: CGSize) -> CGPoint {
        CGPoint(
            x: CGFloat(index) * Self.step(width: size.width, count: count),
            y: Self.inset + (1 - points[index]) * (size.height - Self.inset * 2)
        )
    }

    private func markerX(_ marker: Int, in size: CGSize) -> CGFloat {
        min(max(CGFloat(marker) * Self.step(width: size.width, count: count), 1), size.width - 1)
    }

    private func select(at x: CGFloat, width: CGFloat) {
        guard let onSelect, count > 1 else { return }
        let index = Int((x / Self.step(width: width, count: count)).rounded())
        onSelect(min(max(index, 0), count - 1))
    }

    private static func step(width: CGFloat, count: Int) -> CGFloat {
        count > 1 ? width / CGFloat(count - 1) : 0
    }
}

#if os(iOS)
private struct ScrubGesture: UIGestureRecognizerRepresentable {
    let onChange: (CGPoint?) -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.25
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        switch recognizer.state {
        case .began, .changed:
            onChange(context.converter.localLocation)
        default:
            onChange(nil)
        }
    }
}
#endif
