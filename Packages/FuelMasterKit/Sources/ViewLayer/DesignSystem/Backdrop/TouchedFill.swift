import SwiftUI

/// Filled by a shader that gives way to fingers: drawn on every frame while a touch moves it, and
/// otherwise only when something it shows changes.
struct TouchedFill: View {
    /// Takes this view's frame in global coordinates, and the touch in the view's own.
    let shader: (_ frame: CGRect, _ touch: TouchMotion.Pose) -> Shader

    @Environment(\.backdropTouch) private var touch

    var body: some View {
        TimelineView(.animation(paused: !(touch?.isMoving ?? false))) { timeline in
            let pose = touch?.pose(at: timeline.date) ?? TouchMotion.Pose()
            GeometryReader { proxy in
                let frame = proxy.frame(in: .global)
                Rectangle().fill(shader(frame, pose.offsetBy(dx: -frame.minX, dy: -frame.minY)))
            }
        }
    }
}
