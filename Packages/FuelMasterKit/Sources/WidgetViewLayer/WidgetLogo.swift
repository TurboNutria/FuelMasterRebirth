import DesignTokens
#if os(iOS)
import DomainLayer
import SwiftUI

/// Preserve logo detail in accented widgets.
struct WidgetLogo: View {
    let brand: Brand?
    let size: CGFloat

    var body: some View {
        if let brand {
            BrandLogo(brand: brand, size: size, rendersInTintedWidget: true)
        } else {
            StationLogo(brand: nil, size: size)
        }
    }
}
#endif
