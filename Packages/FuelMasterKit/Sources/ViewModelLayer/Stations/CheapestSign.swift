import DomainLayer
import Foundation

/// The board's first price, lit: the cheapest stations nearby.
public struct CheapestSign: Sendable, Equatable {
    public let price: Price
    /// Everyone selling at it, up to five; with more, the first four.
    public let stations: [StationListRow]
    /// The rest, behind "N más".
    public let more: [StationListRow]
    /// Against the stations' own province. Nil when they're in different ones, or it isn't known.
    public let belowAverage: Decimal?
    public let level: PriceLevel?

    static let holds = 5, folded = 4
}

extension StationListContent {
    /// Only with the cheapest first, and neither "Medias" nor "Caras" picked.
    public var sign: CheapestSign? {
        guard sort == .cheapest, filter == .all || filter == .cheap,
              let band = bands.first, let first = band.items.first else { return nil }
        let shown = band.items.count > CheapestSign.holds ? CheapestSign.folded : band.items.count
        let isOneProvince = Set(band.items.map(\.summary.station.provinceID)).count == 1
        return CheapestSign(
            price: first.summary.price,
            stations: Array(band.items.prefix(shown)),
            more: Array(band.items.dropFirst(shown)),
            belowAverage: isOneProvince ? first.belowAverage : nil,
            level: isOneProvince ? first.provinceLevel : nil
        )
    }

    /// The board under the sign: from the second price on, after the rest of the first once it's opened.
    /// - Parameter opened: the price whose rest was opened. Any other price starts closed.
    public func bands(under sign: CheapestSign?, opened: Decimal?) -> [PriceBand<StationListRow>] {
        guard let sign else { return bands }
        let price = sign.price.amount
        let rest = opened == price && !sign.more.isEmpty ? [PriceBand(price: price, items: sign.more)] : []
        return rest + bands.dropFirst()
    }
}
