import DesignTokens
import SwiftUI

extension View {
    /// Floats this over the map on glass of our own that looks like the iPad's sidebar, for the layouts
    /// that can't have one.
    func panelGlass() -> some View {
        let shape = RoundedRectangle(cornerRadius: 34)
        return self
            .clipShape(shape)
            .background {
                Color.clear
                    .glassEffect(.regular, in: shape)
                    .overlay { PanelCoat.ourGlass.clipShape(shape) }
                    // Its empty places take touches too, or they'd reach the map.
                    .contentShape(shape)
                    .onTapGesture {}
            }
            // Before the map, or VoiceOver would go through every pin on it to reach the list.
            .accessibilitySortPriority(1)
    }

    /// Out of sight while `isHidden`: moved away, never removed, so a panel's scroll position and search
    /// text survive.
    func movedAway(_ isHidden: Bool, by offset: CGSize) -> some View {
        self
            .offset(isHidden ? offset : .zero)
            .allowsHitTesting(!isHidden)
            .accessibilityHidden(isHidden)
    }
}
