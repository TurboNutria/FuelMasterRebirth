import CoreGraphics
import Foundation
import MapKit
import Metal
import ViewModelLayer

struct PriceHeatmapImage: Sendable {
    let bounds: MKMapRect
    let image: CGImage
    let minimum: Decimal
    let maximum: Decimal
}

actor MetalPriceHeatmap {
    static let shared = MetalPriceHeatmap()

    private enum RenderError: Error { case metalUnavailable, renderingFailed }

    private struct GPU {
        let device: any MTLDevice
        let queue: any MTLCommandQueue
        let pipeline: any MTLComputePipelineState

        init() throws {
            guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
                throw RenderError.metalUnavailable
            }
            let library = try device.makeLibrary(source: MetalPriceHeatmap.kernel, options: nil)
            guard let function = library.makeFunction(name: "priceHeatmap") else {
                throw RenderError.renderingFailed
            }
            self.device = device
            self.queue = queue
            pipeline = try device.makeComputePipelineState(function: function)
        }
    }

    private var gpu: GPU?

    func render(_ input: MapPriceSamples) throws -> PriceHeatmapImage? {
        try Task.checkCancellation()
        guard input.samples.count >= 3,
              let minimum = input.samples.map(\.amount).min(), let maximum = input.samples.map(\.amount).max()
        else { return nil }

        let bounds = input.bounds
        let northwest = MKMapPoint(CLLocationCoordinate2D(latitude: bounds.maxLatitude, longitude: bounds.minLongitude))
        let southeast = MKMapPoint(CLLocationCoordinate2D(latitude: bounds.minLatitude, longitude: bounds.maxLongitude))
        let rect = MKMapRect(x: northwest.x, y: northwest.y, width: southeast.x - northwest.x,
                             height: southeast.y - northwest.y).intersection(.world)
        guard !rect.isEmpty, !rect.isNull else { return nil }

        // Use square Mercator cells and bound the texture size even on wide map viewports.
        let mapPointMeters = MKMetersPerMapPointAtLatitude((bounds.minLatitude + bounds.maxLatitude) / 2)
        let cellSize = max(max(rect.width, rect.height) / 320, 150 / mapPointMeters)
        let width = Int(ceil(rect.width / cellSize))
        let height = Int(ceil(rect.height / cellSize))
        let metersPerCell = cellSize * mapPointMeters
        let radius = Float(min(10, max(2, 1_500 / metersPerCell)))
        let low = NSDecimalNumber(decimal: minimum).floatValue
        let high = NSDecimalNumber(decimal: maximum).floatValue

        var cells = [SIMD2<Float>](repeating: .zero, count: width * height)
        for sample in input.samples {
            let point = MKMapPoint(sample.coordinate.location)
            let x = min(width - 1, max(0, Int((point.x - rect.minX) / rect.width * Double(width))))
            let y = min(height - 1, max(0, Int((point.y - rect.minY) / rect.height * Double(height))))
            let amount = NSDecimalNumber(decimal: sample.amount).floatValue
            cells[y * width + x] += SIMD2(high > low ? (amount - low) / (high - low) : 0.5, 1)
        }

        let gpu = try gpu ?? GPU()
        self.gpu = gpu
        let pixels = try rasterize(cells, width: width, height: height, radius: radius, using: gpu)
        try Task.checkCancellation()
        guard stride(from: 3, to: pixels.count, by: 4).contains(where: { pixels[$0] > 0 }) else { return nil }
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let provider = CGDataProvider(data: pixels as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: width * 4, space: colorSpace,
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
        else { throw RenderError.renderingFailed }
        return PriceHeatmapImage(bounds: rect, image: image, minimum: minimum, maximum: maximum)
    }

    private func rasterize(_ cells: [SIMD2<Float>], width: Int, height: Int, radius: Float, using gpu: GPU) throws -> Data {
        let size = width * height * 4
        let input = cells.withUnsafeBytes { bytes in
            bytes.baseAddress.flatMap {
                gpu.device.makeBuffer(bytes: $0, length: bytes.count, options: .storageModeShared)
            }
        }
        guard let input, let output = gpu.device.makeBuffer(length: size, options: .storageModeShared),
              let command = gpu.queue.makeCommandBuffer(), let encoder = command.makeComputeCommandEncoder()
        else { throw RenderError.renderingFailed }

        var dimensions = SIMD2(UInt32(width), UInt32(height))
        var radius = radius
        encoder.setComputePipelineState(gpu.pipeline)
        encoder.setBuffer(input, offset: 0, index: 0)
        encoder.setBuffer(output, offset: 0, index: 1)
        encoder.setBytes(&dimensions, length: MemoryLayout.size(ofValue: dimensions), index: 2)
        encoder.setBytes(&radius, length: MemoryLayout.size(ofValue: radius), index: 3)
        encoder.dispatchThreads(MTLSize(width: width, height: height, depth: 1),
                                threadsPerThreadgroup: MTLSize(width: gpu.pipeline.threadExecutionWidth, height: 4, depth: 1))
        encoder.endEncoding()
        command.commit()
        command.waitUntilCompleted()
        guard command.status == .completed else { throw RenderError.renderingFailed }
        return Data(bytes: output.contents(), count: size)
    }

    // Each pixel averages nearby prices by distance. Sparse areas remain transparent.
    private static let kernel = """
    #include <metal_stdlib>
    using namespace metal;

    kernel void priceHeatmap(device const float2 *cells [[buffer(0)]],
                             device uchar4 *pixels [[buffer(1)]],
                             constant uint2 &size [[buffer(2)]],
                             constant float &radius [[buffer(3)]],
                             uint2 pixel [[thread_position_in_grid]]) {
        if (any(pixel >= size)) return;
        float2 totals = float2(0);
        float count = 0;
        int extent = int(ceil(radius));
        for (int y = -extent; y <= extent; ++y) {
            for (int x = -extent; x <= extent; ++x) {
                int2 neighbor = int2(pixel) + int2(x, y);
                if (any(neighbor < int2(0)) || any(neighbor >= int2(size))) continue;
                float2 offset = float2(x, y);
                float weight = 1.0 - dot(offset, offset) / (radius * radius);
                if (weight <= 0.0) continue;
                float2 cell = cells[uint(neighbor.y) * size.x + uint(neighbor.x)];
                count += cell.y;
                totals += cell * weight * weight;
            }
        }

        uint index = pixel.y * size.x + pixel.x;
        if (count < 3.0 || totals.y <= 0.0) {
            pixels[index] = uchar4(0);
            return;
        }
        float3 color = mix(float3(0.10, 0.45, 0.85), float3(0.96, 0.38, 0.08),
                           clamp(totals.x / totals.y, 0.0, 1.0));
        float alpha = 0.68 * smoothstep(0.0, 1.5, totals.y);
        pixels[index] = uchar4(round(float4(color * alpha, alpha) * 255.0));
    }
    """
}
