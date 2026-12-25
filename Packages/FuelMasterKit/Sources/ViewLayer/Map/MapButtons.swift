import DesignTokens
import SwiftUI

/// The map's own two buttons on one piece of glass, as in Maps: centre on the user, and the heat map.
struct MapButtons: View {
    let showsHeatmap: Bool
    let onCenter: () -> Void
    let onToggleHeatmap: () -> Void

    @Environment(\.accentColors) private var accent

    var body: some View {
        VStack(spacing: 0) {
            button("location.fill", Text("Centrar en mi ubicación", bundle: .module), action: onCenter)
            button(showsHeatmap ? "square.3.layers.3d.top.filled" : "square.3.layers.3d",
                   Text("Mapa de calor de precios", bundle: .module), action: onToggleHeatmap)
                .accessibilityAddTraits(showsHeatmap ? .isSelected : [])
        }
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    private func button(_ systemImage: String, _ label: Text, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(accent.tint)
                .frame(minWidth: 44, minHeight: 48)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityShowsLargeContentViewer {
            Image(systemName: systemImage)
            label
        }
    }
}
