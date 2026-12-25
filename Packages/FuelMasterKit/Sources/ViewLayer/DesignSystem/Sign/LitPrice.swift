import DesignTokens
import DomainLayer
import SwiftUI

/// A price in a sign's glowing amber digits. "€/l" goes without saying; "€/kg" is the exception, so
/// it's said.
struct LitPrice: View {
    let price: Price
    let level: PriceLevel?
    let size: CGFloat
    var shrinksToFit = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            BoardPrice(amount: price.amount, level: level, size: size, color: ColorTokens.signAmber, shrinksToFit: shrinksToFit)
                .shadow(color: Color(hex: 0xFFAA32).opacity(0.45), radius: 13)
            if price.unit == .kilogram {
                Text(price.unit.pricePerUnit)
                    .font(.subheadline)
                    .foregroundStyle(ColorTokens.signSecondary)
                    .fixedSize()
            }
        }
    }
}
