import SwiftUI

/// What every page is drawn on: car paint under the forecourt's lights, shaded by the GPU (see
/// `Backdrop.metal`).
enum Chapa {
    /// - Parameters:
    ///   - page: the whole page, in the space of the view being filled.
    ///   - scroll: how far the page has scrolled.
    ///   - sign: the lit sign on the page, if it has one, in the same space.
    ///   - touch: how the page gives way to a finger, in the same space.
    static func shader(page: CGRect, scroll: CGFloat, isDark: Bool, sign: CGRect?, touch: TouchMotion.Pose) -> Shader {
        ShaderLibrary.bundle(.module).bodywork(
            .float4(page.minX, page.minY, page.width, page.height),
            .float(scroll),
            .float(isDark ? 1 : 0),
            sign.map { .float4($0.midX, $0.midY, $0.width / 2, $0.height / 2) } ?? .float4(0, 0, 0, 0),
            .float3(touch.finger.x, touch.finger.y, touch.press),
            .float2(touch.wake),
            touch.ringsArgument
        )
    }

    /// Builds the GPU program ahead of the first page, which would otherwise wait for it.
    static func prepare() async {
        try? await shader(page: CGRect(x: 0, y: 0, width: 402, height: 874), scroll: 0, isDark: false, sign: nil,
                          touch: TouchMotion.Pose()).compile(as: .shapeStyle)
    }

    /// `-FMFlatPage YES` draws pages flat, for the accessibility audits: Xcode measures text
    /// against a shaded page wrongly.
    static var isFlat: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "FMFlatPage")
        #else
        false
        #endif
    }
}

extension TouchMotion.Pose {
    /// Four numbers for each ring. One ring that does nothing when there are none, as an array
    /// can't be empty.
    var ringsArgument: Shader.Argument {
        .floatArray(rings.isEmpty ? [0, 0, 0, 0] : rings.flatMap { ring in
            [Float(ring.place.x), Float(ring.place.y), Float(ring.age), Float(ring.strength)]
        })
    }
}

extension EnvironmentValues {
    /// Whether pages are shaded. With Reduce Transparency or Increase Contrast they're flat, and so
    /// is everything that would otherwise let them through.
    var isShaded: Bool {
        !accessibilityReduceTransparency && colorSchemeContrast != .increased && !Chapa.isFlat
    }
}
