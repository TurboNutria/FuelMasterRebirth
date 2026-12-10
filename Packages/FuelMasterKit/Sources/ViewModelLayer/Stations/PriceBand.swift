import DomainLayer
import Foundation

/// Gasolineras sorted by price, as a price board: one band per price, holding every station that
/// sells at it, so eight rows of "1,449" read as one line of the board.
public struct PriceBand<Item>: Identifiable {
    public let price: Decimal
    public let items: [Item]
    public var id: Decimal { price }

    public init(price: Decimal, items: [Item]) {
        self.price = price
        self.items = items
    }

    /// Groups runs of equal prices, keeping the order the items came in. Only neighbours merge,
    /// so a list that isn't sorted by price still shows every station once and in order.
    public static func bands(_ items: [Item], price: (Item) -> Decimal) -> [PriceBand] {
        var bands: [PriceBand] = []
        for item in items {
            let amount = price(item)
            if let last = bands.last, last.price == amount {
                bands[bands.count - 1] = PriceBand(price: amount, items: last.items + [item])
            } else {
                bands.append(PriceBand(price: amount, items: [item]))
            }
        }
        return bands
    }
}

extension PriceBand: Sendable where Item: Sendable {}
extension PriceBand: Equatable where Item: Equatable {}

extension StationListContent {
    /// The rows as a price board, cheapest first when the list is sorted that way.
    public var bands: [PriceBand<StationListRow>] {
        PriceBand.bands(rows) { $0.summary.price.amount }
    }
}
