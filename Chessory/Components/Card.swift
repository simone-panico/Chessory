import SwiftUI

extension View {
    func card(isHighlighted: Bool = false) -> some View {
        padding(.horizontal, 14)
            .frame(minHeight: 52)
            .background(Color(.tertiarySystemBackground), in: .rect(cornerRadius: 18))
            .overlay {
                if isHighlighted {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(.tint, lineWidth: 2)
                }
            }
    }
}
