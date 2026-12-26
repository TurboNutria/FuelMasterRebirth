import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// Every fuel the station sells, on one lit sign like the one on its forecourt: the chosen one
/// large, with its gap to the average and the cost of a full tank, and the others in rows under it.
struct StationSign: View {
    let detail: StationDetail
    let product: Product

    @Environment(\.displayFormat) private var format
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let price = detail.price {
                chosen(price)
            } else {
                notSold
            }
            if !detail.otherPrices.isEmpty {
                RowSeparator().padding(.vertical, 12)
                ForEach(detail.otherPrices, id: \.product) { other($0) }
            }
        }
        .signPadding()
        .signPanel()
    }

    @ViewBuilder private func chosen(_ price: Price) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            tagAndGap
            SignPrice(price, level: detail.level, size: 104) {}
                .padding(.top, 14)
                .padding(.bottom, 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: StationSpeech.price(price, level: detail.level, belowAverage: detail.belowAverage,
                                                               format: format)))
        if let cost = detail.fuelCost { TankCostRow(cost: cost) }
    }

    @ViewBuilder private var tagAndGap: some View {
        let gap = GapLine(belowAverage: detail.belowAverage).font(.subheadline.weight(.medium))
        let stacked = VStack(alignment: .leading, spacing: 8) {
            FuelTag(product: product)
            gap
        }
        // As in SignPrice, the text size decides first.
        if typeSize.isAccessibilitySize {
            stacked
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    FuelTag(product: product)
                    Spacer(minLength: 0)
                    gap
                }
                stacked
            }
        }
    }

    private var notSold: some View {
        VStack(alignment: .leading, spacing: 10) {
            FuelTag(product: product).accessibilityHidden(true)
            Text("Esta gasolinera no vende \(String(localized: product.displayName))", bundle: .module)
                .font(.callout)
                .foregroundStyle(ColorTokens.signText)
        }
    }

    private func other(_ price: Price) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            FuelTag(product: price.product)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            LitPrice(price: price, level: nil, size: 32)
        }
        .padding(.vertical, typeSize.isAccessibilitySize ? 6 : 0)
        .frame(minHeight: 46)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: StationSpeech.price(price, level: nil, belowAverage: nil, format: format)))
    }
}
