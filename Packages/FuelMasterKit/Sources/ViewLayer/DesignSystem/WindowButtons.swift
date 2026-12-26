import SwiftUI

extension View {
    /// For a row at the top of the screen: starts beside the buttons an iPad window has in its corner,
    /// rather than under them. The system's bars do this by themselves. It takes their room from the
    /// row's own width, so the row should span the screen, and does nothing inside a scroll view.
    func besideWindowButtons() -> some View { containerCornerOffset(.leading, sizeToFit: true) }
}
