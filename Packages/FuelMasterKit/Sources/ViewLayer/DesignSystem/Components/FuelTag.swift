import DesignTokens
import DomainLayer
import SwiftUI

/// A fuel's name on its pump label colour: diesel yellow, 95 green, 98 dark green, gas blue.
/// Premium grades are the outline of their base colour, made to read on a sign.
struct FuelTag: View {
    let product: Product

    private static let corners: CGFloat = 7

    var body: some View {
        let look = Self.look(for: product)
        Text(product.displayName)
            .font(.footnote.weight(.bold))
            .foregroundStyle(look.outlined ? look.color : look.label)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(look.outlined ? .clear : look.color, in: .rect(cornerRadius: Self.corners))
            .overlay {
                if look.outlined { RoundedRectangle(cornerRadius: Self.corners).strokeBorder(look.color, lineWidth: 1) }
            }
    }

    /// The filled green and blue are deeper than the outlines, so that white reads on them (4.7:1).
    static func look(for product: Product) -> (color: Color, label: Color, outlined: Bool) {
        let yellow = Color(hex: 0xF5C400), ink = Color(hex: 0x1C1B19)
        return switch product {
        case .diesel: (yellow, ink, false)
        case .dieselPremium, .renewableDiesel: (yellow, ink, true)
        case .petrol95E5: (Color(hex: 0x27853E), .white, false)
        case .petrol95Premium: (Color(hex: 0x2E9E4A), .white, true)
        case .petrol98E5: (Color(hex: 0x0F5A26), .white, false)
        case .lpg, .adBlue: (Color(hex: 0x3477BC), .white, false)
        case .cng, .lng: (Color(hex: 0x3E8EE0), .white, true)
        }
    }
}
