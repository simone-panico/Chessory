import SwiftUI

struct PageIndicatorView: View {
    let count: Int
    let selectedIndex: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == selectedIndex ? Color.accentColor : Color(.systemGray4))
                    .frame(width: index == selectedIndex ? 16 : 6, height: 6)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: selectedIndex)
    }
}
