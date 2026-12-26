import DesignTokens
import SwiftUI

/// Rows on see-through plates, for Ajustes, its pages and the welcome's lists. Not a `List`, which draws
/// its own backgrounds and hairlines. It leaves the page to whoever shows it: the welcome's is wider than
/// its lists, and a second one drawn in here showed as a column on the iPad.
struct SettingsList<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Metrics.signMargin)
                .padding(.bottom, 24)
        }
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
