import DomainLayer
import MapKit
import SwiftUI
import ViewModelLayer

/// Reports changes of its visible part: resizing it, or a sidebar sliding over it, moves the visible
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
    /// The map less its margins, which cover what lies over it: the bars, and the iPad's sidebar. The
    /// part its region and its camera's centre are about.
    var visiblePart: CGRect {
        #if canImport(UIKit)
        bounds.inset(by: layoutMargins)
        #else
        bounds
        #endif
    }
}
