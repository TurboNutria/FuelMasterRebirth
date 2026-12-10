import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// "Diésel ⌄" as the screen's title: the fuel is what the board lists, so it names the screen.
struct FuelTitleMenu: View {
    let product: Product
    let products: [Product]
    let onSelect: (Product) -> Void

    var body: some View {
        Menu {
            FuelPicker(product: product, products: products, onSelect: onSelect)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(product.displayName)
                    .font(.screenTitle)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Image(systemName: "chevron.down")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.tint)
            }
            .frame(minHeight: 44)
        }
        .plainAccentMenu()
        .accessibilityLabel(Text("Combustible", bundle: .module))
        .accessibilityValue(Text(product.displayName))
        .accessibilityAddTraits(.isHeader)
    }
}

/// "Más barata ⌄" in the header line, where the segmented control used to sit.
struct SortMenu: View {
    @Binding var sort: StationSort

    var body: some View {
        Menu {
            Picker(selection: $sort) {
                Text("Más barata", bundle: .module).tag(StationSort.cheapest)
                Text("Más cerca", bundle: .module).tag(StationSort.nearest)
            } label: {
                Text("Ordenar", bundle: .module)
            }
        } label: {
            // 44 pt tall to tap, though the line it sits in is shorter.
            label.fontWeight(.medium).frame(minHeight: 44)
        }
        .plainAccentMenu()
        .accessibilityLabel(Text("Ordenar", bundle: .module))
        .accessibilityValue(label)
    }

    private var label: Text {
        switch sort {
        case .cheapest: Text("Más barata", bundle: .module)
        case .nearest: Text("Más cerca", bundle: .module)
        }
    }
}
