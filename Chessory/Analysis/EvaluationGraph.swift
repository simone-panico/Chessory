import SwiftUI

struct EvaluationGraph: View {
    let points: [Double]
    let count: Int
    var classifications: [MoveClassification] = []
    var marker: Int?
    var onSelect: ((Int) -> Void)?
    @State private var scrubLocation: CGPoint?

    private static let dotRadius: CGFloat = 4

    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.evalBlack))
                let step = Self.step(width: size.width, count: count)
                let x = { (index: Int) in CGFloat(index) * step }
                let y = { (index: Int) in (1 - points[index]) * size.height }
                let inside = { (value: CGFloat, margin: CGFloat, length: CGFloat) in min(max(value, margin), length - margin) }
                if points.count > 1, count > 1 {
                    var area = Path()
                    area.move(to: CGPoint(x: 0, y: size.height))
                    for index in points.indices {
                        area.addLine(to: CGPoint(x: x(index), y: y(index)))
                    }
                    area.addLine(to: CGPoint(x: x(points.count - 1), y: size.height))
                    area.closeSubpath()
                    context.fill(area, with: .color(.white))
                }
                var midline = Path()
                midline.move(to: CGPoint(x: 0, y: size.height / 2))
                midline.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                context.stroke(midline, with: .color(.gray.opacity(0.6)), lineWidth: 1)
                if let marker {
                    let markerX = inside(x(marker), 1, size.width)
                    var line = Path()
                    line.move(to: CGPoint(x: markerX, y: 0))
                    line.addLine(to: CGPoint(x: markerX, y: size.height))
                    context.stroke(line, with: .color(.accentColor), lineWidth: 2)
                }
                let radius = Self.dotRadius
                for (index, classification) in classifications.enumerated()
                where classification.isNotable && classification != .book && points.indices.contains(index + 1) {
                    let center = CGPoint(x: inside(x(index + 1), radius, size.width), y: inside(y(index + 1), radius, size.height))
                    let dot = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: dot), with: .color(classification.color))
                }
                if scrubLocation != nil, let marker, points.indices.contains(marker) {
                    let knob = CGRect(x: inside(x(marker), 6, size.width) - 6, y: inside(y(marker), 6, size.height) - 6, width: 12, height: 12)
                    context.fill(Path(ellipseIn: knob), with: .color(.white))
                    context.stroke(Path(ellipseIn: knob), with: .color(.accentColor), lineWidth: 3)
                }
            }
            .contentShape(.rect)
            .onTapGesture { location in
                select(at: location.x, width: proxy.size.width)
            }
            .gesture(ScrubGesture { scrubLocation = $0 })
            .onChange(of: scrubLocation) { _, location in
                if let location {
                    select(at: location.x, width: proxy.size.width)
                }
            }
        }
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
