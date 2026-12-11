import Foundation
import Testing
import ViewModelLayer

@Suite("Price board bands")
struct PriceBandTests {
    private func price(_ text: String) -> Decimal { Decimal(string: text)! }

    @Test func equalPricesShareABand() {
        let prices = ["1.449", "1.449", "1.449", "1.459", "1.465", "1.465"].map(price)
        let bands = PriceBand.bands(prices) { $0 }
        #expect(bands.map(\.price) == ["1.449", "1.459", "1.465"].map(price))
        #expect(bands.map(\.items.count) == [3, 1, 2])
    }

    /// Sorted by distance, prices repeat out of order: only neighbours merge, so nothing moves.
    @Test func onlyNeighboursMerge() {
        let prices = ["1.449", "1.459", "1.449"].map(price)
        let bands = PriceBand.bands(prices) { $0 }
        #expect(bands.map(\.items.count) == [1, 1, 1])
    }

    @Test func noRowsNoBands() {
        #expect(PriceBand<Decimal>.bands([]) { $0 }.isEmpty)
    }
}
