import DesignTokens
import SwiftUI
import ViewModelLayer

/// Closes the detail when it isn't pushed (sheet, pane, inspector). The system close button: its
/// glyph, label and glass come from the bar; the glyph stays neutral, as orange is kept for
/// "Cómo llegar".
struct CloseDetailButton: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        Button(role: .close, action: close)
            .tint(ColorTokens.textPrimary)
    }

    private func close() {
        router.select(nil)
    }
}
