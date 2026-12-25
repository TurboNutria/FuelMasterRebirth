import DesignTokens
import SwiftUI

extension View {
    /// The room between a sign's edge and what's on it. Apart from the panel, so that a button on
    /// the sign can still reach its edges.
    func signPadding() -> some View {
        padding(.vertical, 18).padding(.horizontal, 20)
    }

    /// The forecourt's price sign: a dark panel in light and dark mode, whose light falls on the page
    /// around it. One per page.
    func signPanel() -> some View { modifier(SignPanel()) }
}

private struct SignPanel: ViewModifier {
    static let corners: CGFloat = 30

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.isOnSign, true)
            .background(ColorTokens.sign, in: .rect(cornerRadius: Self.corners))
            .overlay {
                RoundedRectangle(cornerRadius: Self.corners)
                    .strokeBorder(.white.opacity(0.10), lineWidth: 0.75)
                    .allowsHitTesting(false)
            }
            .litSign()
    }
}
