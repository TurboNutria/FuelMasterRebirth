import SwiftUI

/// "Editar" / "Hecho": turns reordering on and off.
struct FavoritesEditButton: View {
    @Binding var isEditing: Bool
    let isEnabled: Bool

    var body: some View {
        Button(action: toggle) {
            isEditing ? Text("Hecho", bundle: .module) : Text("Editar", bundle: .module)
        }
        .disabled(!isEnabled)
    }

    private func toggle() {
        withAnimation { isEditing.toggle() }
    }
}
