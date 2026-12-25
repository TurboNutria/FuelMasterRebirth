import SwiftUI
import ViewModelLayer

/// A price against its area's average: "↓ 0,065 bajo la media" in green, "↑ 0,004 sobre la
/// media" in red, "En la media" in grey. Shown under the detail's price, in the widgets and on
/// the watch, each with its own font. Nothing when the average isn't known.
public struct GapLine: View {
    /// Average minus price: positive is below the average.
    let belowAverage: Decimal?
    let colored: Bool
    let spacing: CGFloat

    @Environment(\.displayFormat) private var format
    @Environment(\.isOnSign) private var isOnSign

    public init(belowAverage: Decimal?, colored: Bool = true, spacing: CGFloat = 4) {
        self.belowAverage = belowAverage
        self.colored = colored
        self.spacing = spacing
    }

    public var body: some View {
        if let gap = belowAverage {
            HStack(spacing: spacing) {
                if gap != 0 { Image(systemName: gap > 0 ? "arrow.down" : "arrow.up").imageScale(.small) }
                Text(verbatim: Self.text(gap, format: format))
            }
            .monospacedDigit()
            .foregroundStyle(colored ? color(gap) : Color.primary)
        }
    }

    /// The words without the arrow, which is also how VoiceOver reads them.
    public nonisolated static func text(_ belowAverage: Decimal, format: DisplayFormat) -> String {
        let amount = format.price(abs(belowAverage))
        if belowAverage > 0 { return String(localized: "\(amount) bajo la media", bundle: .module) }
        if belowAverage < 0 { return String(localized: "\(amount) sobre la media", bundle: .module) }
        return String(localized: "En la media", bundle: .module)
    }

    private func color(_ gap: Decimal) -> Color {
        if gap > 0 { return isOnSign ? ColorTokens.signGreen : ColorTokens.priceDown }
        if gap < 0 { return isOnSign ? ColorTokens.signRed : ColorTokens.priceUp }
        return isOnSign ? ColorTokens.signSecondary : ColorTokens.textSecondary
    }
}
