import DomainLayer
import SwiftUI
import ViewModelLayer

/// A price as the forecourt sign shows it ("1,44⁹"): condensed digits of equal width, with the
/// third decimal smaller and raised. The level is in the ink, as on the neutral pins.
public struct BoardPrice: View {
    let amount: Decimal
    let level: PriceLevel?
    /// Overrides the level's ink: the sign's lit digits, or a hero price in plain ink.
    let color: Color?
    /// Shrinks to the width it's given instead of growing past it (the screen's one large figure).
    let shrinksToFit: Bool

    @ScaledMetric private var size: CGFloat

    @Environment(\.priceScale) private var scale
    @Environment(\.displayFormat) private var format
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    /// `size` is the digits' height at the default text size; it scales with Dynamic Type.
    public init(amount: Decimal, level: PriceLevel?, size: CGFloat = 36, color: Color? = nil,
                shrinksToFit: Bool = false) {
        self.shrinksToFit = shrinksToFit
        self.amount = amount
        self.level = level
        self.color = color
        _size = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle)
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            if differentiateWithoutColor, let arrow {
                Image(systemName: arrow).font(.system(size: size * 0.45, weight: .heavy))
            }
            Text("\(main)\(last)")
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(shrinksToFit ? 0.4 : 1)
        }
        .foregroundStyle(color ?? ink)
        .fixedSize(horizontal: !shrinksToFit, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var digits: String { format.price(amount) }

    private var main: Text {
        Text(verbatim: String(digits.dropLast()))
            .font(.system(size: size, weight: .semibold).width(.condensed))
    }

    /// Cap tops line up: the small digit sits up by the difference in cap heights.
    private var last: Text {
        Text(verbatim: String(digits.suffix(1)))
            .font(.system(size: size * 0.58, weight: .semibold).width(.condensed))
            .baselineOffset(size * 0.42 * 0.7)
    }

    /// The pin ink, which reads on the page; monochrome's cheap pin is a fill, so its colour inks.
    private var ink: Color {
        let colors = PriceLevelColors.pin(for: level, scale: scale)
        return colors.rim == nil ? colors.background : colors.foreground
    }

    private var arrow: String? {
        switch level {
        case .cheap: "arrow.down"
        case .expensive: "arrow.up"
        case .average, nil: nil
        }
    }

    private var accessibilityText: Text {
        let price = format.priceWithCurrency(amount)
        guard let level else { return Text(price) }
        return Text("\(price), \(level.spokenName)", bundle: .module, comment: "Price and its level: 1,859 €, barata")
    }
}

#Preview("Board prices") {
    VStack(alignment: .leading, spacing: 12) {
        BoardPrice(amount: 1.449, level: .cheap)
        BoardPrice(amount: 1.699, level: .average)
        BoardPrice(amount: 1.789, level: .expensive, size: 22)
    }
    .padding()
}
