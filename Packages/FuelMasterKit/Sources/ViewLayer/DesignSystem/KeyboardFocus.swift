import SwiftUI

extension View {
    /// Lets a scroll view take the keyboard's focus itself, without showing it. On an iPad with a
    /// keyboard the system looks for something to focus wherever the view stops scrolling; at some
    /// places it never settled, and redrew for as long as the screen was up (iPadOS 26.5).
    func takesKeyboardFocus() -> some View { focusable().focusEffectDisabled() }
}
