import SwiftUI

struct EvaluationGraph: View {
    let points: [Double]
    let count: Int

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.evalBlack))
            if points.count > 1, count > 1 {
                let step = size.width / CGFloat(count - 1)
                var area = Path()
                area.move(to: CGPoint(x: 0, y: size.height))
                for (index, point) in points.enumerated() {
                    area.addLine(to: CGPoint(x: CGFloat(index) * step, y: (1 - point) * size.height))
                }
                area.addLine(to: CGPoint(x: CGFloat(points.count - 1) * step, y: size.height))
                area.closeSubpath()
                context.fill(area, with: .color(.white))
            }
            var midline = Path()
            midline.move(to: CGPoint(x: 0, y: size.height / 2))
            midline.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            context.stroke(midline, with: .color(.gray.opacity(0.6)), lineWidth: 1)
        }
        .accessibilityLabel("Evaluation graph")
    }
}
