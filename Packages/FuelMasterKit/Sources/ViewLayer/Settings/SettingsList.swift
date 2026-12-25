import DesignTokens
import SwiftUI

/// The page shared by Ajustes, Apariencia, Fuente y aviso legal and the welcome fuel list: rows on
/// see-through plates. Not a `List`, which draws its own backgrounds and hairlines.
struct SettingsList<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Metrics.signMargin)
                .padding(.bottom, 24)
        }
        .screenBackdrop()
    }
}

/// A plate of rows, with a grey title above it if they need one.
struct SettingsSection<Content: View>: View {
    let title: Text?
    /// Under the plate before it, or the page's title.
    var spacingAbove: CGFloat = 26
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                title
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(ColorTokens.textSecondary)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 20)
            }
            PlateRows { content }
        }
        .padding(.top, spacingAbove)
    }
}

extension SettingsSection {
    init(_ title: Text?, spacingAbove: CGFloat = 26, @ViewBuilder content: () -> Content) {
        self.title = title
        self.spacingAbove = spacingAbove
        self.content = content()
    }
}
