import Metal
import SwiftUI
import Testing
@testable import ViewLayer

/// Draws Chapa, or the coat on a panel's glass, from the app's own shader, with fingers and rings all
/// over it, and answers with the darkest and the lightest it gets. The GPU does the comparing too:
/// reading 760 pages back pixel by pixel takes a debug build minutes.
@MainActor final class PageProbe {
    static var shared: PageProbe {
        get throws { try made.get() }
    }

    private static let made = Result { try PageProbe() }

    private let device: any MTLDevice
    private let queue: any MTLCommandQueue
    private let pipeline: any MTLComputePipelineState

    /// Laid out like the kernel's `Input`.
    private struct Input {
        var bounds: SIMD4<Float>, sign: SIMD4<Float>, finger: SIMD4<Float>, plate: SIMD4<Float>
        /// The glass under a panel's coat, with how thick the coat is as its fourth number. Zero for a page.
        var glass: SIMD4<Float>
        var wake: SIMD2<Float>, scroll: Float, dark: Float, rings: Int32, unused: SIMD3<Int32> = .zero
    }

    private static let kernel = """

    struct Input { float4 bounds, sign, finger, plate, glass; float2 wake; float scroll, dark; int rings; int3 unused; };
    kernel void probe(uint2 id [[thread_position_in_grid]], constant Input &in [[buffer(0)]],
                      device const float *rings [[buffer(1)]], device atomic_uint *range [[buffer(2)]]) {
        float2 position = float2(id) + 0.5;
        float3 page;
        if (in.glass.a > 0) {
            float4 thin = float4(coat(position, in.bounds, in.dark, in.glass.a, in.finger.xyz, in.wake, rings, in.rings));
            page = thin.rgb + in.glass.rgb * (1 - thin.a);
        } else {
            page = float3(bodywork(position, in.bounds, in.scroll, in.dark, in.sign, in.finger.xyz, in.wake, rings, in.rings).rgb);
        }
        // As the screen shows it, in 8 bits, with the plate over it.
        float3 seen = rint(mix(saturate(page), in.plate.rgb, in.plate.a) * 255) / 255;
        uint light = uint(luminance(linearized(seen)) * 1e8);
        atomic_fetch_min_explicit(&range[0], light, memory_order_relaxed);
        atomic_fetch_max_explicit(&range[1], light, memory_order_relaxed);
    }
    """

    private init() throws {
        let shader = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../Sources/ViewLayer/DesignSystem/Backdrop/Backdrop.metal")
        let source = try String(contentsOf: shader, encoding: .utf8).replacing("[[stitchable]] ", with: "")
        device = try #require(MTLCreateSystemDefaultDevice())
        queue = try #require(device.makeCommandQueue())
        let library = try device.makeLibrary(source: source + Self.kernel, options: nil)
        pipeline = try device.makeComputePipelineState(function: #require(library.makeFunction(name: "probe")))
    }

    /// The page's darkest and lightest relative luminance, with `plate` over it if there is one. For a
    /// panel, its coat's over glass of that colour.
    func luminance(in scheme: ColorScheme, plate: Color?,
                   panel: (coat: PanelCoat, glass: Color)? = nil) throws -> ClosedRange<Double> {
        let range = try #require(device.makeBuffer(bytes: [UInt32.max, 0], length: 8))
        let fill = plate?.resolved(in: scheme)
        let glass = panel.map { panel -> SIMD4<Float> in
            let color = panel.glass.resolved(in: scheme)
            return [color.red, color.green, color.blue, Float(scheme == .dark ? panel.coat.dark : panel.coat.light)]
        }
        // A phone's page with its sign, the same scrolled away, an iPad's and the one beside its map. Or
        // an iPad's side panel.
        let pages: [(size: SIMD2<Float>, scroll: Float, hasSign: Bool)] = panel == nil
            ? [([402, 874], 0, true), ([402, 874], 600, false), ([1032, 1376], 0, true), ([340, 1376], 0, true)]
            : [([320, 1334], 0, false)]
        let commands = try #require(queue.makeCommandBuffer()), encoder = try #require(commands.makeComputeCommandEncoder())
        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(range, offset: 0, index: 2)
        for page in pages {
            let sign: SIMD4<Float> = page.hasSign ? [page.size.x / 2, 262, page.size.x / 2 - 20, 90] : .zero
            for touch in Touch.all(on: page.size) {
                var input = Input(bounds: [0, 0, page.size.x, page.size.y], sign: sign, finger: SIMD4(touch.finger, 0),
                                  plate: fill.map { [$0.red, $0.green, $0.blue, $0.opacity] } ?? .zero, glass: glass ?? .zero,
                                  wake: touch.wake, scroll: page.scroll, dark: scheme == .dark ? 1 : 0, rings: Int32(touch.rings.count))
                encoder.setBytes(&input, length: MemoryLayout<Input>.stride, index: 0)
                encoder.setBytes(touch.rings, length: touch.rings.count * MemoryLayout<Float>.stride, index: 1)
                encoder.dispatchThreads(MTLSize(width: Int(page.size.x), height: Int(page.size.y), depth: 1),
                                        threadsPerThreadgroup: MTLSize(width: 16, height: 16, depth: 1))
            }
        }
        encoder.endEncoding()
        commands.commit()
        commands.waitUntilCompleted()
        if let error = commands.error { throw error }
        let ends = range.contents().bindMemory(to: UInt32.self, capacity: 2)
        return Double(ends[0]) / 1e8 ... Double(ends[1]) / 1e8
    }
}

/// One moment of a finger on the page, as the shader takes it.
private struct Touch {
    /// Where it is, and how far the page gives way.
    var finger: SIMD3<Float> = .zero
    var wake: SIMD2<Float> = .zero
    /// x, y, age and strength of each ring.
    var rings: [Float] = [0, 0, 0, 0]

    /// None; one held, springing back and dragged on a grid; then forty places at random, always the
    /// same ones, with four rings each.
    static func all(on size: SIMD2<Float>) -> [Touch] {
        var seed: UInt64 = 7
        func chance() -> Float {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Float(seed >> 40) / Float(1 << 24)
        }
        var all = [Touch()]
        for y in stride(from: Float(0.03), through: 0.97, by: 0.188) {
            for x in [Float(0.08), 0.5, 0.92] {
                let place = SIMD2(x, y) * size
                all.append(Touch(finger: SIMD3(place, 1), wake: place))
                all.append(Touch(finger: SIMD3(place, -0.31), wake: place, rings: [place.x, place.y, 0.22, 1]))
                all.append(Touch(finger: SIMD3(place, 1.1), wake: place + [0, 260]))
            }
        }
        for _ in 0..<40 {
            let place = SIMD2(chance(), chance()) * size, spread: Float = chance() < 0.5 ? 0 : 160
            let rings = (0..<4).flatMap { ring -> [Float] in
                let x = place.x + (chance() - 0.5) * spread, y = place.y + (chance() - 0.5) * spread
                return [x, y, 0.05 + Float(ring) * 0.12 + chance() * 0.3, 1]
            }
            let drag = SIMD2((chance() - 0.5) * 300, (chance() - 0.5) * 500)
            all.append(Touch(finger: SIMD3(place, chance() * 1.4 - 0.35), wake: place + drag, rings: rings))
        }
        return all
    }
}
