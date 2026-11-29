import SwiftUI

@Observable
final class TabBarVisibility {
    private var hidingScreens: Set<UUID> = []

    var isHidden: Bool {
        !hidingScreens.isEmpty
    }

    fileprivate func hide(for screen: UUID) {
        hidingScreens.insert(screen)
    }

    fileprivate func show(for screen: UUID) {
        hidingScreens.remove(screen)
    }
}

extension View {
    func hidesTabBar() -> some View {
        modifier(TabBarHider())
    }
}

private struct TabBarHider: ViewModifier {
    @Environment(TabBarVisibility.self) private var visibility: TabBarVisibility?
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var id = UUID()

    func body(content: Content) -> some View {
        content
            .toolbarVisibility(sizeClass == .compact ? .hidden : .automatic, for: .tabBar)
            .onAppear {
                visibility?.hide(for: id)
            }
            .onDisappear {
                visibility?.show(for: id)
            }
    }
}
