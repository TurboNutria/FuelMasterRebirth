import DomainLayer
import SwiftUI
import ViewModelLayer

/// The order, as an icon in the bar. The icon doesn't say which one is on; VoiceOver does.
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
            Image(systemName: "arrow.up.arrow.down").barIcon()
        }
        .plainAccentMenu()
        .accessibilityLabel(Text("Ordenar", bundle: .module))
        .accessibilityValue(current)
    }

    private var current: Text {
        switch sort {
        case .cheapest: Text("Más barata", bundle: .module)
        case .nearest: Text("Más cerca", bundle: .module)
        }
    }
}
