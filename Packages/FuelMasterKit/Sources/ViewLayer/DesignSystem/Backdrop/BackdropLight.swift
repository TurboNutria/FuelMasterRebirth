import SwiftUI

/// What moves the light on a page while it's on screen. A class that only the backdrop reads, so
/// scrolling redraws the backdrop and not the screen on top of it.
@MainActor @Observable final class BackdropLight {
    /// How far the page has scrolled, in points.
    var scroll: CGFloat = 0
    /// The lit sign on the page, in global coordinates: a named space isn't found from inside a
    /// NavigationStack.
    var sign: CGRect?
}

extension EnvironmentValues {
    /// The light of the page around, if there is one.
    @Entry var backdropLight: BackdropLight?
}
