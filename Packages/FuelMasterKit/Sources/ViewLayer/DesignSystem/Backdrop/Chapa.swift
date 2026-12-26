import SwiftUI

/// What every page is drawn on: car paint under the forecourt's lights, shaded by the GPU (see
/// `Backdrop.metal`). And the light of the same evening on the glass of a panel.
enum Chapa {
    /// The whole page.
    /// - Parameters:
    ///   - scroll: how far it has scrolled.
    ///   - sign: the lit sign on it, if it has one, in the page's own space.
    ///   - touch: how it gives way to a finger, in the same space.
    static func page(size: CGSize, scroll: CGFloat, isDark: Bool, sign: CGRect?, touch: TouchMotion.Pose) -> Shader {
        ShaderLibrary.bundle(.module).bodywork(
            .float4(0, 0, size.width, size.height),
            .float(scroll),
            .float(isDark ? 1 : 0),
            sign.map { .float4($0.midX, $0.midY, $0.width / 2, $0.height / 2) } ?? .float4(0, 0, 0, 0),
            .float3(touch.finger.x, touch.finger.y, touch.press),
            .float2(touch.wake),
            touch.ringsArgument
        )
    }

    /// The coat on a panel's glass (see `PanelCoat`), with the touch in the panel's own space.
    static func coat(size: CGSize, thickness: Double, isDark: Bool, touch: TouchMotion.Pose) -> Shader {
        ShaderLibrary.bundle(.module).coat(
            .float4(0, 0, size.width, size.height),
            .float(isDark ? 1 : 0),
            .float(thickness),
            .float3(touch.finger.x, touch.finger.y, touch.press),
            .float2(touch.wake),
            touch.ringsArgument
        )
    }

    /// Builds the GPU programs ahead of the first page and panel, which would otherwise wait for them.
    static func prepare() async {
        let size = CGSize(width: 402, height: 874), touch = TouchMotion.Pose()
        try? await page(size: size, scroll: 0, isDark: false, sign: nil, touch: touch).compile(as: .shapeStyle)
        try? await coat(size: size, thickness: 1, isDark: false, touch: touch).compile(as: .shapeStyle)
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
