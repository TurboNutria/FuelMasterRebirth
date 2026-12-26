import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// "Últimos 7 días", on a plate: the station's line in the accent, the dashed area average, and
/// min / max / change.
struct HistoryCard: View {
    let chart: HistoryChart
    let provinceName: String
    let compact: Bool
    let onRetry: () -> Void

    private enum Mode: Hashable { case chart, calendar }
    @State private var mode: Mode = .chart

    @Environment(\.displayFormat) private var format

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Historial de precios", bundle: .module)
                    .font(.headline)
                    .foregroundStyle(ColorTokens.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if chart.isLoading { ProgressView().controlSize(.small) }
            }
            Picker(selection: $mode) {
                Text("Gráfico", bundle: .module).tag(Mode.chart)
                Text("Calendario", bundle: .module).tag(Mode.calendar)
            } label: {
                Text("Historial de precios", bundle: .module)
            }
            .pickerStyle(.segmented)

            if mode == .chart {
                Text("Últimos 7 días", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(ColorTokens.textSecondary)
                HistoryChartView(chart: chart, compact: compact)
                    .frame(height: compact ? 100 : 160)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(chartSummary))
                    .accessibilityChartDescriptor(audioGraph)
                HistoryLegend(provinceName: provinceName)
                if !compact { HistoryStats(chart: chart) }
            } else {
                HistoryCalendarView(history: chart.history)
            }
            if chart.isIncomplete && !chart.isLoading {
                HStack {
                    Text("Faltan días: no se pudo descargar el historial.", bundle: .module)
                        .font(.caption)
                        .foregroundStyle(ColorTokens.textSecondary)
                    Spacer(minLength: 8)
                    Button(action: onRetry) {
                        // Caption-sized text, but the usual 44 pt tap height.
                        Text("Reintentar", bundle: .module)
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                    }
                    .font(.caption.weight(.semibold))
                }
            }
        }
        .padding(.vertical, 16)
        .plate()
    }

    /// Audio Graphs: VoiceOver can play the week as tones and step through each day.
    private var audioGraph: HistoryAudioGraph {
        HistoryAudioGraph(station: chart.stationPoints, average: chart.averagePoints, range: chart.range,
                          summary: chartSummary, averageName: String(localized: "Media de \(provinceName)", bundle: .module),
                          format: format)
    }

    /// «Últimos 7 días: entre 1,859 € y 1,879 €. Media de Madrid entre 1,923 € y 1,928 €.»
    private var chartSummary: String {
        var parts: [String] = []
        if let minimum = chart.minimum, let maximum = chart.maximum {
            parts.append(minimum == maximum
                ? String(localized: "Últimos 7 días: \(format.priceWithCurrency(minimum)) todos los días.", bundle: .module)
                : String(localized: "Últimos 7 días: entre \(format.priceWithCurrency(minimum)) y \(format.priceWithCurrency(maximum)).",
                         bundle: .module))
        }
        if let area = chart.areaRange {
            parts.append(String(localized: "Media de \(provinceName) entre \(format.priceWithCurrency(area.minimum)) y \(format.priceWithCurrency(area.maximum)).",
                                bundle: .module))
        }
        return parts.joined(separator: " ")
    }
}
