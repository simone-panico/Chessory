import SwiftUI

extension View {
    func detectsWideLayout(_ isWide: Binding<Bool>) -> some View {
        onGeometryChange(for: Bool.self) { proxy in
            proxy.size.width - proxy.size.height >= 280
        } action: { wide in
            isWide.wrappedValue = wide
        }
    }
}
