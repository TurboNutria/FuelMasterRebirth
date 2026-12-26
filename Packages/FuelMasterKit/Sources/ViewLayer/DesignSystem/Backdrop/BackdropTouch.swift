import SwiftUI
#if os(iOS)
import UIKit
#endif

/// The finger on the screen, as the pages see it. One for the whole window, in global coordinates,
/// so a ring that starts on a tab's icon runs out over the page that tab opens.
@MainActor @Observable final class BackdropTouch {
    /// Lets a delayed review request detect new interaction without redrawing on each touch.
    @ObservationIgnored private(set) var touchCount = 0
    /// Whether the pages are still moving from a touch, and so drawn every frame.
    private(set) var isMoving = false
    /// Read on every frame while they are, so it needn't announce its changes.
    @ObservationIgnored private var motion = TouchMotion()
    @ObservationIgnored private var restsAt = Date.now

    func began(at place: CGPoint, animates: Bool = true) {
        touchCount += 1
        guard animates else { return }
        motion.began(at: place, time: Date.now.timeIntervalSinceReferenceDate)
        move()
    }

    func moved(to place: CGPoint) {
        guard motion.isDown else { return }
        motion.moved(to: place, time: Date.now.timeIntervalSinceReferenceDate)
        move()
    }

    func ended(at place: CGPoint) {
        guard motion.isDown else { return }
        motion.ended(at: place, time: Date.now.timeIntervalSinceReferenceDate)
        move()
    }

    /// How the pages give way in the frame due at `date`. The last frame, which brings them to rest, shows
    /// them as they are now instead: after something held the app up, its date can be from when the finger
    /// was still down, and the pages would stay like that.
    func pose(at date: Date) -> TouchMotion.Pose {
        motion.pose(at: (isMoving ? date : .now).timeIntervalSinceReferenceDate)
    }

    /// Keeps the pages moving until this touch has settled; then nothing is drawn until the next.
    private func move() {
        restsAt = .now + TouchMotion.settling
        guard !isMoving else { return }
        isMoving = true
        Task {
            while restsAt > .now { try? await Task.sleep(for: .seconds(restsAt.timeIntervalSinceNow)) }
            isMoving = false
        }
    }
}

extension EnvironmentValues {
    @Entry var backdropTouch: BackdropTouch?
}

extension View {
    /// Lets the shaded pages inside feel every touch: on rows, on the tab bar, while scrolling.
    /// Once at the root, and once on each sheet, which is outside the root's views.
    func movesBackdrop() -> some View { modifier(MovesBackdrop()) }
}

private struct MovesBackdrop: ViewModifier {
    @Environment(\.backdropTouch) private var outer
    @State private var own = BackdropTouch()

    func body(content: Content) -> some View {
        let touch = outer ?? own
        content
            .environment(\.backdropTouch, touch)
            #if os(iOS)
            .gesture(TouchWatcher(touch: touch))
            #endif
    }
}

#if os(iOS)
/// Follows the first finger without taking part: it never recognises a gesture and never holds up
/// or cancels a touch, so taps, scrolls, swipes and menus go on as if it weren't there. SwiftUI's
/// own drag gesture, tried from the start of a touch, competes with the scroll views.
private struct TouchWatcher: UIGestureRecognizerRepresentable {
    let touch: BackdropTouch

    func makeUIGestureRecognizer(context: Context) -> Recognizer {
        let recognizer = Recognizer()
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesBegan = false
        recognizer.delaysTouchesEnded = false
        let converter = context.converter
        recognizer.onChange = { [touch] phase in
            let place = converter.location(in: .global)
            switch phase {
            case .began:
                // The page holds still with Reduce Motion, and in Low Power Mode, where drawing
                // every frame is just what to avoid. A touch that never began goes nowhere.
                let isStill = UIAccessibility.isReduceMotionEnabled || ProcessInfo.processInfo.isLowPowerModeEnabled
                touch.began(at: place, animates: !isStill)
            case .moved: touch.moved(to: place)
            default: touch.ended(at: place)
            }
        }
        return recognizer
    }

    final class Recognizer: UIGestureRecognizer {
        var onChange: ((UITouch.Phase) -> Void)?
        private var finger: UITouch?

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            for touch in touches {
                if finger == nil {
                    finger = touch
                    onChange?(.began)
                } else {
                    ignore(touch, for: event)
                }
            }
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) { onChange?(.moved) }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { finish() }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { finish() }

        override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }

        override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }

        private func finish() {
            guard finger != nil else { return }
            onChange?(.ended)
            finger = nil
            state = .failed
        }
    }
}
#endif
