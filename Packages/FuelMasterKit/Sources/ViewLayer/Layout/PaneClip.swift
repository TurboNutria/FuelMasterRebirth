import SwiftUI

/// Clips a collapsed pane to nothing. An open one isn't clipped: its background goes on under the
/// safe area to the edge of the screen, which `clipped()` cut off.
struct PaneClip: Shape {
    let isOpen: Bool

    func path(in rect: CGRect) -> Path {
        // Far past any safe area.
        Path(isOpen ? rect.insetBy(dx: -500, dy: -500) : rect)
    }
}
