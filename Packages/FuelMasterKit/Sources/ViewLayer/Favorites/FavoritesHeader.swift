import DesignTokens
import SwiftUI
import ViewModelLayer

/// Favoritos' title with Editar beside it (under it at the largest text sizes), where there's no room
/// for the bar and they scroll away with the rows.
struct FavoritesHeader: View {
    let viewModel: FavoritesViewModel
    @Binding var isEditing: Bool

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // A stack and not a group: a list row whose only content changes kind is taken for a new row.
        VStack(alignment: .leading, spacing: 0) {
            let title = ScreenTitle(Text("Favoritos", bundle: .module))
            let editButton = FavoritesEditButton(isEditing: $isEditing, isEnabled: viewModel.state.content != nil)
                .font(.body.weight(.semibold))
                // Borderless keeps the accent tint inside a plain list row and limits the tap to the text.
                .buttonStyle(.borderless)
            if typeSize.isAccessibilitySize {
                // Title alone, as in Gasolineras, so it doesn't run into Editar.
                VStack(alignment: .leading, spacing: 8) { title; editButton }
            } else {
                HStack(alignment: .lastTextBaseline) {
                    title
                    Spacer(minLength: 8)
                    editButton
                }
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 16)
    }
}
