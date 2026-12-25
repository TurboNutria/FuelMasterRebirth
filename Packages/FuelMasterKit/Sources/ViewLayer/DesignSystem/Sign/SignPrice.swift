import DesignTokens
import DomainLayer
import SwiftUI

/// A sign's large price, with something small on the digits' baseline at the other edge: the gap to
/// the average, or the change since yesterday. When both don't fit, the small part goes under the
/// digits, which then shrink to the sign's width rather than being cut.
struct SignPrice<Beside: View>: View {
    let price: Price
    let level: PriceLevel?
    let size: CGFloat
    let beside: Beside

    @Environment(\.dynamicTypeSize) private var typeSize

    init(_ price: Price, level: PriceLevel?, size: CGFloat, @ViewBuilder beside: () -> Beside) {
        self.price = price
        self.level = level
        self.size = size
        self.beside = beside()
    }

    var body: some View {
        // Not left to ViewThatFits at accessibility sizes: it kept the one-line layout there and cut
        // both.
        if typeSize.isAccessibilitySize {
            stacked
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    LitPrice(price: price, level: level, size: size)
                    Spacer(minLength: 0)
                    beside
                }
                stacked
            }
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 4) {
            LitPrice(price: price, level: level, size: size, shrinksToFit: true)
            beside
        }
    }
}
