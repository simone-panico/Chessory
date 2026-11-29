import SwiftUI

nonisolated struct BoardArrow: Shape {
    let points: [CGPoint]
    let width: CGFloat

    func path(in rect: CGRect) -> Path {
        let tip = points[points.count - 1]
        let previous = points[points.count - 2]
        let headLength = width * 1.8
        let headWidth = width * 2.2
        let atTip = CGAffineTransform(translationX: tip.x, y: tip.y)
            .rotated(by: atan2(tip.y - previous.y, tip.x - previous.x))

        var shaft = Path()
        shaft.addLines(points.dropLast() + [CGPoint(x: -headLength, y: 0).applying(atTip)])

        var head = Path()
        head.addLines([
            .zero,
            CGPoint(x: -headLength, y: -headWidth / 2),
            CGPoint(x: -headLength, y: headWidth / 2),
        ])
        head.closeSubpath()

        return shaft
            .strokedPath(StrokeStyle(lineWidth: width, lineJoin: .miter))
            .union(head.applying(atTip))
    }
}

extension Color {
    static let arrow = Color(red: 1, green: 0.67, blue: 0).opacity(0.8)
}
