import SwiftUI

enum WideLayout {
    static let sideColumnMinWidth: CGFloat = 340
}

extension View {
    func detectsWideLayout(_ isWide: Binding<Bool>) -> some View {
        onGeometryChange(for: Bool.self) { proxy in
            proxy.size.width > proxy.size.height
        } action: { wide in
            isWide.wrappedValue = wide
        }
    }
}
