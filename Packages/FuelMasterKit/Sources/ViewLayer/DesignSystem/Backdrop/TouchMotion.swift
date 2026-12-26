import SwiftUI

/// How a page gives way under a finger: a dent that follows it, a groove that closes behind it
/// and, once it lifts, a wobble and a ring that runs out across the page.
///
/// Nothing here runs by itself. Each touch leaves springs behind, and `pose(at:)` says where they
/// have got to, so the page works out only the frames it draws.
struct TouchMotion {
    /// The page at one moment, in the coordinates of the touches.
    struct Pose {
        var finger = CGPoint.zero
        /// Where the finger was a moment ago; the groove runs from here to the finger.
        var wake = CGPoint.zero
        /// 0 at rest, 1 held down. Swings past 0 as the page springs back.
        var press = 0.0
        var rings: [(place: CGPoint, age: Double, strength: Double)] = []

        func offsetBy(dx: CGFloat, dy: CGFloat) -> Pose {
            func moved(_ point: CGPoint) -> CGPoint { CGPoint(x: point.x + dx, y: point.y + dy) }
            return Pose(finger: moved(finger), wake: moved(wake), press: press,
                        rings: rings.map { (moved($0.place), $0.age, $0.strength) })
        }
    }

    private struct Ring {
        let place: CGPoint, start: TimeInterval, strength: Double
    }

    private static let follow = Spring(response: 0.09, dampingRatio: 1)
    private static let trail = Spring(response: 0.50, dampingRatio: 1)
    private static let give = Spring(response: 0.32, dampingRatio: 0.70)
    private static let recover = Spring(response: 0.62, dampingRatio: 0.34)
    /// After the last touch everything has settled within this.
    static let settling: TimeInterval = 1.9

    private var finger = Glide(CGPoint.zero.animatableData)
    private var wake = Glide(CGPoint.zero.animatableData)
    private var press = Glide(0.0)
    private var rings: [Ring] = []
    private(set) var isDown = false
    private var start = CGPoint.zero

    mutating func began(at place: CGPoint, time: TimeInterval) {
        // The last dent, if it hasn't healed yet, slides over to the new finger.
        if abs(press.value(at: time)) < 0.05 {
            finger.jump(to: place.animatableData, at: time)
            wake.jump(to: place.animatableData, at: time)
        } else {
            finger.go(to: place.animatableData, at: time, by: Self.follow)
            wake.go(to: place.animatableData, at: time, by: Self.follow)
        }
        press.go(to: 1, at: time, by: Self.give)
        isDown = true
        start = place
    }

    mutating func moved(to place: CGPoint, time: TimeInterval) {
        guard isDown else { return }
        finger.go(to: place.animatableData, at: time, by: Self.follow)
        wake.go(to: place.animatableData, at: time, by: Self.trail)
    }

    mutating func ended(at place: CGPoint, time: TimeInterval) {
        guard isDown else { return }
        isDown = false
        // A flick carries the light on a little, and it slows down as it fades.
        let speed = finger.velocity(at: time)
        var ahead = place.animatableData
        ahead += speed.scaled(by: 0.14)
        finger.go(to: ahead, at: time, by: Self.trail)
        wake.go(to: ahead, at: time, by: Self.trail)
        // A quick tap still sinks in before it springs back.
        press.go(to: 0, at: time, by: Self.recover, push: max(0, 7 * (0.8 - press.value(at: time))))
        let travelled = hypot(place.x - start.x, place.y - start.y)
        rings.removeAll { time - $0.start > Self.settling }
        rings.append(Ring(place: place, start: time, strength: travelled < 12 ? 1 : 0.55))
        rings = rings.suffix(4)
    }

    func pose(at time: TimeInterval) -> Pose {
        var pose = Pose(press: press.value(at: time))
        pose.finger.animatableData = finger.value(at: time)
        pose.wake.animatableData = wake.value(at: time)
        pose.rings = rings.compactMap { ring in
            let age = time - ring.start
            return age >= 0 && age < Self.settling ? (ring.place, age, ring.strength) : nil
        }
        return pose
    }
}

/// A value carried to its target by a spring, from wherever it was and as fast as it was going.
private struct Glide<Value: VectorArithmetic> {
    private var from: Value
    private var way = Value.zero
    private var speed = Value.zero
    private var start: TimeInterval = 0
    private var spring = Spring()

    init(_ value: Value) { from = value }

    func value(at time: TimeInterval) -> Value {
        from + spring.value(target: way, initialVelocity: speed, time: max(0, time - start))
    }

    func velocity(at time: TimeInterval) -> Value {
        spring.velocity(target: way, initialVelocity: speed, time: max(0, time - start))
    }

    mutating func go(to target: Value, at time: TimeInterval, by spring: Spring, push: Value = .zero) {
        let value = value(at: time), velocity = velocity(at: time)
        (from, way, speed, start, self.spring) = (value, target - value, velocity + push, time, spring)
    }

    mutating func jump(to value: Value, at time: TimeInterval) {
        (from, way, speed, start) = (value, .zero, .zero, time)
    }
}
