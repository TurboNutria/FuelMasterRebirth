import SwiftUI

/// What the pages are drawn on. A trial (2026-12-24): three grounds shaded by the GPU to choose
/// from, and the flat colour the app had. The shaders are in `Backdrop.metal`.
enum BackdropStyle: String, CaseIterable {
    case bodywork, film, relief, flat

    /// Where the choice is kept. In a debug build Apariencia has a picker for it, and
    /// `-FMBackdrop film` sets it at launch.
    static let key = "FMBackdrop"

    /// - Parameters:
    ///   - page: the whole page, in the space of the view being filled.
    ///   - sign: the lit sign on the page, if it has one, in the same space.
    ///   - touch: how the page gives way to a finger, in the same space.
    ///   - land: the stations the relief is made of (see `BackdropLand`).
    /// - Returns: nil for the flat colour.
    func shader(page: CGRect, scroll: CGFloat, isDark: Bool, sign: CGRect?, touch: TouchMotion.Pose, land: [Float]) -> Shader? {
        let library = ShaderLibrary.bundle(.module)
        let bounds: Shader.Argument = .float4(page.minX, page.minY, page.width, page.height)
        let dark: Shader.Argument = .float(isDark ? 1 : 0)
        let lamp: Shader.Argument = sign.map { .float4($0.midX, $0.midY, $0.width / 2, $0.height / 2) } ?? .float4(0, 0, 0, 0)
        let finger: Shader.Argument = .float3(touch.finger.x, touch.finger.y, touch.press), wake: Shader.Argument = .float2(touch.wake)
        // One that does nothing when there are none, as an array can't be empty.
        let rings: Shader.Argument = .floatArray(touch.rings.isEmpty ? [0, 0, 0, 0] : touch.rings.flatMap { ring in
            [Float(ring.place.x), Float(ring.place.y), Float(ring.age), Float(ring.strength)]
        })
        return switch self {
        case .bodywork: library.bodywork(bounds, .float(scroll), dark, lamp, finger, wake, rings)
        case .film: library.film(bounds, .float(scroll), dark, lamp, finger, wake, rings)
        case .relief: library.relief(bounds, .float(scroll), dark, lamp, finger, wake, rings, .floatArray(land))
        case .flat: nil
        }
    }

    /// Builds the GPU programs ahead of the first page, which would otherwise wait for them.
    static func prepare() async {
        for style in allCases {
            try? await style.shader(page: CGRect(x: 0, y: 0, width: 402, height: 874), scroll: 0, isDark: false, sign: nil,
                                    touch: TouchMotion.Pose(), land: BackdropLand.sample)?.compile(as: .shapeStyle)
        }
    }
}
