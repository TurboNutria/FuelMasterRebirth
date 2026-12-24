import SwiftUI

/// What moves the light on a page while it's on screen. A class that only the backdrop reads, so
/// scrolling redraws the backdrop and not the screen on top of it.
///
/// Both frames are in global coordinates: a named space isn't found from inside a NavigationStack.
@MainActor @Observable final class BackdropLight {
    /// How far the page has scrolled, in points.
    var scroll: CGFloat = 0
    /// The lit sign on the page.
    var sign: CGRect?
    /// The whole page, out to its edges. A screen inside it (in the side panel) draws its own piece
    /// of this one, so there's no seam between them.
    var page: CGRect?
}

extension EnvironmentValues {
    /// The backdrop of the page around, if there is one.
    @Entry var backdropLight: BackdropLight?
}
