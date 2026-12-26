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

    /// «Ballenoil. Diésel, 1,859 euros, barata. Abierta 24 horas. A 1,4 kilómetros.», with whatever
    /// else the place shows, in the order it's read there.
    @MainActor static func sentence(_ summary: StationSummary, caption: String? = nil, level: PriceLevel?,
                                    hours: HoursSummary, belowAverage: Decimal? = nil, change: PriceChange? = nil,
                                    street: String? = nil, isFavorite: Bool = false, format: DisplayFormat) -> String {
        var parts = [
            summary.station.name,
            price(summary.price, level: level, belowAverage: belowAverage, format: format),
            HoursLabel(hours).spokenText,
        ]
        if let caption { parts.insert(caption, at: 0) }
        if let distance = summary.distance {
            parts.append(String(localized: "A \(format.distance(meters: distance))", bundle: .module, comment: "Distance from you"))
        }
        if let change { parts.append(ChangeLabel(change: change).spokenText) }
        if let street { parts.append(street) }
        if isFavorite { parts.append(String(localized: "Favorita", bundle: .module)) }
        return parts.joined(separator: ". ")
    }
}
