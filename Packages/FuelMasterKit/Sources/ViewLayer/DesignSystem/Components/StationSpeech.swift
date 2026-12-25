import DesignTokens
import DomainLayer
import Foundation
import ViewModelLayer

/// What VoiceOver says about a station where several texts read as one: rows, signs and the preview
/// of a held station.
enum StationSpeech {
    /// «Diésel, 1,439 euros, barata, 0,065 bajo la media», without the parts that aren't known.
    static func price(_ price: Price, level: PriceLevel?, belowAverage: Decimal?, format: DisplayFormat) -> String {
        let product = String(localized: price.product.displayName)
        let amount = format.priceWithCurrency(price.amount)
        var spoken = "\(product), \(amount)"
        if let level {
            spoken = String(localized: "\(product), \(amount), \(level.spokenName)", bundle: .module,
                            comment: "Row: product, price, level")
        }
        if let belowAverage { spoken += ", " + GapLine.text(belowAverage, format: format) }
        return spoken
    }
}
