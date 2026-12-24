import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// The station's other products as its forecourt sign: a dark panel, each fuel on the label
/// colour Spanish pumps use, and its price in lit amber digits.
struct OtherPricesCard: View {
    let prices: [Price]

    @Environment(\.displayFormat) private var format
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            ForEach(prices, id: \.product) { price in
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                    : AnyLayout(HStackLayout(alignment: .center, spacing: 8))
                layout {
                    FuelTag(product: price.product)
                    if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        BoardPrice(amount: price.amount, level: nil, size: 34, color: ColorTokens.signAmber)
                        if price.unit == .kilogram {
                            Text(price.unit.pricePerUnit)
                                .font(.subheadline)
                                .foregroundStyle(ColorTokens.signSecondary)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(minHeight: 56)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(String(localized: price.product.displayName)), \(format.priceWithCurrency(price.amount))"))
            }
        }
        .padding(.vertical, 6)
        .background(ColorTokens.sign, in: .rect(cornerRadius: 22))
        .litSign()
    }
}

/// A fuel's name on its pump label colour: diesel yellow, 95 green, 98 dark green, gas blue.
/// Premium grades are the outline of their base colour.
struct FuelTag: View {
    let product: Product

    var body: some View {
        Text(product.displayName)
            .font(.footnote.weight(.bold))
            .foregroundStyle(look.outlined ? look.color : look.label)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(look.outlined ? .clear : look.color, in: .rect(cornerRadius: 6))
            .overlay {
                if look.outlined { RoundedRectangle(cornerRadius: 6).strokeBorder(look.color, lineWidth: 1) }
            }
    }

    private var look: (color: Color, label: Color, outlined: Bool) {
        let yellow = Color(hex: 0xF5C400), green = Color(hex: 0x2E9E4A), darkGreen = Color(hex: 0x0F5A26)
        let blue = Color(hex: 0x3E8EE0), ink = Color(hex: 0x1C1B19)
        return switch product {
        case .diesel: (yellow, ink, false)
        case .dieselPremium, .renewableDiesel: (yellow, ink, true)
        case .petrol95E5: (green, .white, false)
        case .petrol95Premium: (green, .white, true)
        case .petrol98E5: (darkGreen, .white, false)
        case .lpg, .adBlue: (blue, .white, false)
        case .cng, .lng: (blue, .white, true)
        }
    }
}
