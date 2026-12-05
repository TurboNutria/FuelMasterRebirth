import DesignTokens
import SwiftUI
import ViewModelLayer

/// Mínimo, Máximo and the change over the week, under the chart.
struct HistoryStats: View {
    let chart: HistoryChart

    @Environment(\.displayFormat) private var format
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Three columns at accessibility text sizes left each about a third of the width, too
        // little for "Hoy vs. hace 7 d" and its value, so they stack (as TankCostRow does).
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 12) { stats }
        } else {
            Grid(alignment: .leading, horizontalSpacing: 8) {
                GridRow { stats }
            }
        }
    }

    @ViewBuilder private var stats: some View {
        HistoryStat(title: Text("Mínimo", bundle: .module), value: chart.minimum.map(format.price))
        HistoryStat(title: Text("Máximo", bundle: .module), value: chart.maximum.map(format.price))
        HistoryStat(title: Text("Hoy vs. hace 7 d", bundle: .module), value: changeText)
    }

    /// "+0,010" / "−0,010" in the chips' format, or "Sin cambios".
    private var changeText: String? {
        guard let change = chart.change else { return nil }
        let amount = format.price(abs(change.difference))
        switch change.direction {
        case .up: return "+\(amount)"
        case .down: return "\u{2212}\(amount)"
        case .same: return String(localized: "Sin cambios", bundle: .module)
        }
    }
}
