import DesignTokens
import SwiftUI

extension View {
    /// A see-through plate, which gives rows or a chart a shape on a shaded page. A plain fill and not
    /// glass, as what's on it is content. Solid where pages are flat.
    func plate() -> some View { modifier(Plate()) }
}

/// A plate of rows with hairlines between them.
struct PlateRows<Content: View>: View {
    /// For a long list, whose rows are made as they come on screen.
    var isLazy = false
    @ViewBuilder let content: Content

    var body: some View {
        Group {
            if isLazy {
                LazyVStack(spacing: 0) { rows }
            } else {
                VStack(spacing: 0) { rows }
            }
        }
        .labeledContentStyle(PlateValueStyle())
        .padding(.vertical, 4)
        .plate()
    }

    private var rows: some View {
        Group(subviews: content) { rows in
            ForEach(rows) { row in
                if row.id != rows.first?.id { RowSeparator() }
                // At least 56 pt high.
                row
                    .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                    .padding(.vertical, 12)
            }
        }
    }
}

/// A row's name and its value at the other end, or under it where they don't fit on one line: what
/// `LabeledContent` does by itself only in a `List`.
private struct PlateValueStyle: LabeledContentStyle {
    @Environment(\.dynamicTypeSize) private var typeSize

    func makeBody(configuration: Configuration) -> some View {
        let stacked = VStack(alignment: .leading, spacing: 4) {
            configuration.label
            configuration.content.multilineTextAlignment(.leading)
        }
        // As in SignPrice, the text size decides first.
        if typeSize.isAccessibilitySize {
            stacked
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    configuration.label.fixedSize()
                    Spacer(minLength: 0)
                    // First to choose its width: offered an equal share, it would wrap or lose a part.
                    configuration.content.multilineTextAlignment(.trailing).layoutPriority(1)
                }
                stacked
            }
        }
    }
}

private struct Plate: ViewModifier {
    @Environment(\.isShaded) private var isShaded

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isShaded ? ColorTokens.plate : ColorTokens.surface, in: .rect(cornerRadius: Metrics.plateCorners))
            .overlay {
                RoundedRectangle(cornerRadius: Metrics.plateCorners)
                    .strokeBorder(ColorTokens.plateRim, lineWidth: 0.75)
                    .allowsHitTesting(false)
            }
    }
}
