import DesignTokens
import SwiftUI

/// What lies on a panel's glass, under its text: a thin coat of the page's colour, so the map below
/// never troubles the text. There's no page behind a panel to catch a touch, so the coat lights up.
///
/// Solid and still with Reduce Transparency or Increase Contrast.
struct PanelCoat: View {
    /// How thick it is in each mode, from 0 to 1.
    let light: Double
    let dark: Double

    /// Over the system's sidebar, on iPad.
    static let sidebar = PanelCoat(light: 0.75, dark: 0.55)
    /// Over glass of our own, which on iOS 27 is paler by night than the sidebar's.
    static let ourGlass = PanelCoat(light: 0.75, dark: 0.7)

    @Environment(\.isShaded) private var isShaded
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if isShaded {
            let isDark = colorScheme == .dark
            TouchedFill { frame, touch in
                Chapa.coat(size: frame.size, thickness: isDark ? dark : light, isDark: isDark, touch: touch)
            }
        } else {
            ColorTokens.background
        }
    }
}
