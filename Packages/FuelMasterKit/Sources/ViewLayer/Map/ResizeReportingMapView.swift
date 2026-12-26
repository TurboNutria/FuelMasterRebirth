import DomainLayer
import MapKit
import SwiftUI
import ViewModelLayer

/// Reports changes of its visible part: resizing it, or a panel sliding over it, moves the visible
/// area without moving the camera.
final class ResizeReportingMapView: MKMapView {
    var onResize: (() -> Void)?
    private var lastVisiblePart = CGRect.zero

    #if canImport(UIKit)
    override func layoutSubviews() {
        super.layoutSubviews()
        reportIfResized()
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        reportIfResized()
    }

    override func layoutMarginsDidChange() {
        super.layoutMarginsDidChange()
        reportIfResized()
    }

    /// Nothing under a panel, or VoiceOver says "Mapa" at every gap in the list that lies over it.
    override func accessibilityHitTest(_ point: CGPoint, event: UIEvent?) -> Any? {
        visiblePart.contains(point) ? super.accessibilityHitTest(point, event: event) : nil
    }
    #else
    override func layout() {
        super.layout()
        reportIfResized()
    }
    #endif

    private func reportIfResized() {
        guard visiblePart != lastVisiblePart else { return }
        lastVisiblePart = visiblePart
        onResize?()
    }
}

extension MKMapView {
    /// The map less its margins, which cover what lies over it: the bars, and the panel. The part its
    /// region and its camera's centre are about.
    var visiblePart: CGRect {
        #if canImport(UIKit)
        bounds.inset(by: layoutMargins)
        #else
        bounds
        #endif
    }
}
