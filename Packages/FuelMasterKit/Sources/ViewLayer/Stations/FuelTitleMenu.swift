import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// "Diésel ⌄" as the screen's title: the fuel is what the board lists, so it names the screen. On glass
/// in the bar; in a panel larger and plain, like the other titles there.
struct FuelTitleMenu: View {
    let product: Product
    let products: [Product]
    let onSelect: (Product) -> Void

    @Environment(\.isInPanel) private var isInPanel
    @ScaledMetric(relativeTo: .title) private var size: CGFloat = 25

    var body: some View {
        Menu {
            FuelPicker(product: product, products: products, onSelect: onSelect)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(product.displayName)
                    .font(isInPanel ? .screenTitle : .system(size: size, weight: .bold).width(.condensed))
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Image(systemName: "chevron.down")
                    .font((isInPanel ? Font.title3 : .subheadline).weight(.bold))
                    .foregroundStyle(.tint)
            }
            .padding(.horizontal, isInPanel ? 4 : 18)
            .frame(minHeight: 48)
            .contentShape(.rect)
        }
        .plainAccentMenu()
        .barGlass()
        .accessibilityLabel(Text("Combustible", bundle: .module))
        .accessibilityValue(Text(product.displayName))
        .accessibilityAddTraits(.isHeader)
    }
}
