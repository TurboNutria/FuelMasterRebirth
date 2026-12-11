import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// The level filter as one glass menu, for when the chips don't fit.
struct LevelMenu: View {
    @Binding var selection: LevelFilter

    var body: some View {
        Menu {
            Picker(selection: $selection) {
                ForEach(LevelFilter.allCases, id: \.self) { $0.title.tag($0) }
            } label: {
                Text("Filtro de precio", bundle: .module)
            }
        } label: {
            // 44 pt wide to tap; the glyph stays on the margin.
            FilterIcon(isActive: selection != .all)
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                .contentShape(.rect)
        }
        .plainAccentMenu()
        .accessibilityLabel(Text("Filtro de precio", bundle: .module))
        .accessibilityValue(selection.title)
    }
}
