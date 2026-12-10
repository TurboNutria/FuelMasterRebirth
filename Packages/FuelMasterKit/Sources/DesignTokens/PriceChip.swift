import DomainLayer
import SwiftUI
import ViewModelLayer

/// The coloured price capsule ("1,859") used in rows, cards and pins.
/// Colours come from the user's price scale. With Differentiate Without Colour, cheap and
/// expensive prices also carry ↓ / ↑ (canvas: Accesibilidad).
public struct PriceChip: View {
    public enum Size: Sendable {
        /// Rows and cards (16 pt).
        case regular
        /// Map pins (13 pt).
        case small
    }

    public enum Style: Sendable {
        /// Filled with the level colour (rows, cards).
        case filled
        /// Neutral chip with a hairline and the level in the digits (map pins).
        case pin
        /// The level in the digits, straight on the page (rows). Only a pin that keeps its fill
        /// (monochrome's cheap) gets a capsule.
        case text
    }

    let amount: Decimal?
    let level: PriceLevel?
    let size: Size
    let brand: Brand?
    let style: Style

    @Environment(\.priceScale) private var scale
    @Environment(\.displayFormat) private var format
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    /// A nil amount is the grey "---" placeholder shown on first load. A brand puts its logo
    /// at the front of the capsule (map pins).
    public init(amount: Decimal?, level: PriceLevel?, size: Size = .regular, brand: Brand? = nil, style: Style = .filled) {
        self.amount = amount
        self.level = level
        self.size = size
        self.brand = brand
        self.style = style
    }

    public var body: some View {
        HStack(spacing: 2) {
            if let brand {
                BrandLogo(brand: brand, size: Self.logoSize).padding(.trailing, 2)
            }
            if differentiateWithoutColor, let arrow {
                Image(systemName: arrow).font(.caption.weight(.heavy))
            }
            digits
                .monospacedDigit()
        }
        .foregroundStyle(colors?.foreground ?? ColorTokens.textSecondary)
        .padding(.vertical, brand == nil ? 4 : 3)
        // Bare digits line up with the page margin; a capsule needs room inside it.
        .padding(.horizontal, fill == nil ? 0 : size == .regular ? 10 : 8)
        .padding(.leading, brand == nil ? 0 : -5)
        .background(fill ?? .clear, in: .capsule)
        .overlay {
            if style == .pin, let rim = colors?.rim { Capsule().strokeBorder(rim, lineWidth: 0.5) }
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    /// "1,85⁹": the sign's raised third decimal. The placeholder stays "---".
    private var digits: Text {
        let font = size == .regular ? Font.price : .system(.subheadline, weight: .semibold).width(.condensed)
        guard let amount else { return Text(verbatim: "---").font(font) }
        let text = format.price(amount)
        let small = Font.system(.caption2, weight: .semibold).width(.condensed)
        return Text("\(Text(verbatim: String(text.dropLast())).font(font))\(Text(verbatim: String(text.suffix(1))).font(small).baselineOffset(size == .regular ? 5 : 4))")
    }

    /// Fills the small chip's height, inside a thin rim of the price colour.
    private static let logoSize: CGFloat = 18

    private var colors: PriceLevelColors? {
        switch style {
        case .filled: level.map { PriceLevelColors.colors(for: $0, scale: scale) }
        case .pin, .text: PriceLevelColors.pin(for: level, scale: scale)
        }
    }

    /// The capsule behind the digits, if any. Neutral pins carry a rim; a pin without one keeps
    /// its fill, which is the only capsule the text style draws.
    private var fill: Color? {
        switch style {
        case .filled: colors?.background ?? ColorTokens.cell
        case .pin: colors?.background
        case .text: colors?.rim == nil ? colors?.background : nil
        }
    }

    private var arrow: String? {
        switch level {
        case .cheap: "arrow.down"
        case .expensive: "arrow.up"
        case .average, nil: nil
        }
    }

    private var accessibilityText: Text {
        guard let amount else { return Text("Precio cargando", bundle: .module) }
        let price = format.priceWithCurrency(amount)
        guard let level else { return Text(price) }
        return Text("\(price), \(level.spokenName)", bundle: .module, comment: "Price and its level: 1,859 €, barata")
    }
}

#Preview("Price chips") {
    VStack(spacing: 12) {
        ForEach(PriceScale.allCases, id: \.self) { scale in
            ForEach([PriceChip.Style.filled, .pin, .text], id: \.self) { style in
                HStack {
                    PriceChip(amount: 1.859, level: .cheap, style: style)
                    PriceChip(amount: 1.879, level: .average, style: style)
                    PriceChip(amount: 1.969, level: .expensive, style: style)
                    PriceChip(amount: nil, level: nil, style: style)
                }
            }
            .environment(\.priceScale, scale)
        }
    }
    .padding()
}
