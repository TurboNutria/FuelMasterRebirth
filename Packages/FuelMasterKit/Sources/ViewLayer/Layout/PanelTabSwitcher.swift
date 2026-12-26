import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// Icon-only capsule in place of the tab bar, for layouts without a TabView. Plain, as the panel it's
/// in is the glass.
struct PanelTabSwitcher: View {
    let tabs: [AppTab]
    @Binding var selection: AppTab

    @Environment(\.accentColors) private var accent

    var body: some View {
        HStack(spacing: 6) {
            ForEach(tabs, id: \.self) { tab in
                Button {
                    selection = tab
                } label: {
                    Image(systemName: tab.systemImage)
                        .font(.title3)
                        .symbolVariant(selection == tab ? .fill : .none)
                        .foregroundStyle(selection == tab ? accent.tint : ColorTokens.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if selection == tab { Capsule().fill(accent.fill.opacity(0.18)) }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(selection == tab ? [.isSelected] : [])
            }
        }
        .padding(5)
        .background(ColorTokens.pageCell, in: .capsule)
    }
}
