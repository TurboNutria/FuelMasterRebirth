import DesignTokens
#if os(iOS)
import DomainLayer
import SwiftUI
import ViewModelLayer
import WidgetKit

/// The big price: the cheap colour of the user's scale, plain ink otherwise (as on the detail).
/// Over an hour old it's dimmed ink: a faded level colour fell under 3:1, faded ink stays at 4.5:1.
struct WidgetPrice: View {
    let station: WidgetStation
    let scale: PriceScale
    let isStale: Bool
    let size: CGFloat

    @Environment(\.displayFormat) private var format
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        Text(format.price(station.price))
            .font(.system(size: size, weight: .heavy, design: .rounded))
            .monospacedDigit()
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .foregroundStyle(color)
            .widgetAccentable()
            .opacity(isStale ? 0.6 : 1)
    }

    private var color: Color {
        guard renderingMode == .fullColor, station.level == .cheap, !isStale else { return ColorTokens.textPrimary }
        return PriceLevelColors.colors(for: .cheap, scale: scale).background
    }
}
#endif
