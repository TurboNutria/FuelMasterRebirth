import DomainLayer
import Foundation
import ViewModelLayer

/// The listed stations as the relief's land, three numbers each: across and down the page, with
/// north up, and the price from 0 (the cheapest) to 1 (the dearest).
enum BackdropLand {
    /// Each station is worked out for every pixel, so a long list is thinned to this many.
    private static let limit = 16

    static func land(from rows: [StationListRow]) -> [Float] {
        let step = max(1, (rows.count + limit - 1) / limit)
        let places = stride(from: 0, to: rows.count, by: step).map { index in
            let summary = rows[index].summary
            return (longitude: summary.station.coordinate.longitude, latitude: summary.station.coordinate.latitude,
                    price: NSDecimalNumber(decimal: summary.price.amount).doubleValue)
        }
        guard places.count >= 3 else { return sample }

        func share(_ value: Double, of values: [Double]) -> Double {
            guard let low = values.min(), let high = values.max(), high > low else { return 0.5 }
            return (value - low) / (high - low)
        }
        let longitudes = places.map(\.longitude), latitudes = places.map(\.latitude), prices = places.map(\.price)
        return places.flatMap { place in
            [Float(0.06 + 0.88 * share(place.longitude, of: longitudes)),
             Float(2.05 - 1.90 * share(place.latitude, of: latitudes)),
             Float(share(place.price, of: prices))]
        }
    }

    /// For pages shown before there are any prices.
    static let sample: [Float] = [
        0.18, 0.22, 0.05, 0.78, 0.16, 0.55, 0.45, 0.55, 0.30, 0.95, 0.62, 0.90,
        0.12, 0.85, 0.70, 0.60, 0.98, 0.10, 0.30, 1.25, 0.45, 0.88, 1.22, 0.60,
        0.08, 1.62, 0.95, 0.55, 1.58, 0.75, 0.92, 1.85, 0.25, 0.35, 2.05, 0.40,
    ]
}
