import Foundation
import Testing
@testable import ViewLayer

@Suite("How the page gives way to a finger")
struct TouchMotionTests {
    private let place = CGPoint(x: 100, y: 200)

    @Test func nothingMovesUntilItsTouched() {
        for time in [0, 0.5, 50] {
            let pose = TouchMotion().pose(at: time)
            #expect(pose.press == 0)
            #expect(pose.rings.isEmpty)
        }
    }

    @Test func aHeldFingerPressesThePageAndADragLeavesAGroove() {
        var motion = TouchMotion()
        motion.began(at: place, time: 0)
        #expect(abs(motion.pose(at: 1).press - 1) < 0.02)
        #expect(motion.pose(at: 1).finger == place)
        motion.moved(to: CGPoint(x: 100, y: 500), time: 1)
        // The light keeps up with the finger…
        #expect(motion.pose(at: 1.1).finger.y > 450)
        // …and the groove's end is still on its way.
        #expect(motion.pose(at: 1.1).wake.y < 350)
    }

    @Test func liftingSpringsBackSendsOneRingAndSettles() throws {
        var motion = TouchMotion()
        motion.began(at: place, time: 0)
        motion.ended(at: place, time: 0.5)
        #expect(motion.pose(at: 0.6).rings.count == 1)
        let lowest = try #require((0..<90).map { motion.pose(at: 0.5 + Double($0) / 60).press }.min())
        #expect(lowest < -0.1)
        let settled = motion.pose(at: 0.5 + TouchMotion.settling)
        #expect(settled.rings.isEmpty)
        #expect(abs(settled.press) < 0.01)
    }

    /// The keyboard's first appearance can hold the app up for longer than a touch takes to settle.
    @Test @MainActor func aPageHeldUpMidTouchStillComesToRest() async throws {
        let touch = BackdropTouch()
        touch.began(at: place)
        touch.ended(at: place)
        let lastFrame = Date.now + 0.1
        while touch.isMoving { try await Task.sleep(for: .seconds(0.05)) }
        #expect(abs(touch.pose(at: lastFrame).press) < 0.01)
    }

    @Test @MainActor func touchesStillInterruptAReviewPauseWhenMotionIsOff() {
        let touch = BackdropTouch()
        let before = touch.touchCount
        touch.began(at: place, animates: false)
        touch.ended(at: place)
        #expect(touch.touchCount == before + 1)
        #expect(!touch.isMoving)
    }

    @Test func aFingerThatNeverLandedDoesNothing() {
        var motion = TouchMotion()
        motion.moved(to: place, time: 1)
        motion.ended(at: place, time: 2)
        #expect(motion.pose(at: 2.1).press == 0)
        #expect(motion.pose(at: 2.1).rings.isEmpty)
    }
}
