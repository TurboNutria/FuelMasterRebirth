import MapKit

final class PriceHeatmapOverlay: NSObject, MKOverlay {
    let heatmap: PriceHeatmapImage
    let boundingMapRect: MKMapRect
    let coordinate: CLLocationCoordinate2D

    init(_ heatmap: PriceHeatmapImage) {
        self.heatmap = heatmap
        boundingMapRect = heatmap.bounds
        coordinate = MKMapPoint(x: heatmap.bounds.midX, y: heatmap.bounds.midY).coordinate
    }
}

final class PriceHeatmapRenderer: MKOverlayRenderer {
    private let heatmap: PriceHeatmapImage

    init(overlay: PriceHeatmapOverlay) {
        heatmap = overlay.heatmap
        super.init(overlay: overlay)
    }

    override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {
        let visible = mapRect.intersection(heatmap.bounds)
        guard !visible.isNull, !visible.isEmpty else { return }
        let destination = rect(for: heatmap.bounds)
        context.saveGState()
        context.clip(to: rect(for: visible))
        // Image rows run north to south, matching MapKit's increasing map Y.
        context.translateBy(x: destination.minX, y: destination.maxY)
        context.scaleBy(x: 1, y: -1)
        context.interpolationQuality = .low
        context.draw(heatmap.image, in: CGRect(origin: .zero, size: destination.size))
        context.restoreGState()
    }
}
