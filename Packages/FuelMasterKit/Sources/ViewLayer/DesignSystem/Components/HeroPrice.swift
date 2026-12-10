import DesignTokens
import DomainLayer
import SwiftUI

/// A screen's one large price: 44 pt at the default text size and growing with Dynamic Type,
/// in the cheap colour when it's cheap for the area and plain ink otherwise (Monochrome's cheap
/// fill is ink anyway). Shrinks rather than wrapping.
struct HeroPrice: View {
    let amount: Decimal
    let level: PriceLevel?

    @Environment(\.priceScale) private var scale
    /// BoardPrice scales it with Dynamic Type.
    private let size = Metrics.heroPrice

    var body: some View {
        // The board's digits at hero size; still only cheap is coloured.
        BoardPrice(amount: amount, level: level, size: size,
                   color: level == .cheap ? PriceLevelColors.colors(for: .cheap, scale: scale).background
                                          : ColorTokens.textPrimary,
                   shrinksToFit: true)
    }
}
