import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// "Ver en el mapa": centres the map on the station. In the inspector the detail stays open.
struct ShowOnMapButton: View {
    let station: Station
    let keepsDetail: Bool

    @Environment(AppRouter.self) private var router
    @Environment(MapViewModel.self) private var map

    var body: some View {
        Button(action: showOnMap) {
            // The bottom bar shows a Label as its icon alone, which is what this one wants.
            Label { Text("Ver en el mapa", bundle: .module) } icon: { Image(systemName: "map") }
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                // Neutral, like the rest of the bar: orange is kept for "Cómo llegar".
                .foregroundStyle(.primary)
        }
        // The bottom bar colours its glyphs with the tint, not the foreground style. The system's ink, as
        // it follows the glass: on iOS 26.0 that turns nearly black over a sign, and ours vanished in it.
        .tint(.primary)
        .accessibilityIdentifier("showOnMap")
        .accessibilityShowsLargeContentViewer()
    }

    private func showOnMap() {
        map.focus(on: station.coordinate)
        router.showOnMap(station.id, keepsDetail: keepsDetail)
    }
}
