import DesignTokens
import DomainLayer
import SwiftUI

/// "La más barata": the cheapest favourite as the forecourt sign, a dark panel with its price in
/// lit digits and the full tank under it. The screen's one large figure.
struct BestFavoriteCard: View {
    let best: BestFavorite

    @Environment(\.displayFormat) private var format
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("La más barata", bundle: .module)
                .font(.footnote)
                .foregroundStyle(ColorTokens.signSecondary)
            HStack(spacing: 10) {
                StationLogo(brand: best.summary.station.brand, size: 28)
                Text(best.summary.station.name)
                    .font(.headline)
                    .foregroundStyle(ColorTokens.signText)
                if !typeSize.isAccessibilitySize {
                    Text(best.summary.station.address.street)
                        .font(.subheadline)
                        .foregroundStyle(ColorTokens.signSecondary)
                        .lineLimit(1)
                }
            }
            // Grows with Dynamic Type, then shrinks to fit the panel rather than overflowing it.
            BoardPrice(amount: best.summary.price.amount, level: best.summary.level, size: 88,
                       color: best.summary.level == .cheap ? ColorTokens.signGreen : ColorTokens.signAmber,
                       shrinksToFit: true)
            if let cost = best.fuelCost {
                Text("Depósito lleno (\(format.quantity(cost.quantity, unit: cost.unit))): \(format.money(cost.amount))",
                     bundle: .module)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(ColorTokens.signSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(ColorTokens.sign, in: .rect(cornerRadius: 24))
        .litSign()
        .accessibilityElement(children: .combine)
    }
}
