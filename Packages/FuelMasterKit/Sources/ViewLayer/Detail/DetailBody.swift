import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// The scrolling part of the detail: the station, its lit sign with every fuel, and the price
/// history. `compact` is the narrower inspector, which drops the chart's axis labels and the stats.
struct DetailBody: View {
    let content: StationDetailContent
    let compact: Bool
    let onRetryHistory: () -> Void

    @Environment(\.displayFormat) private var format

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DetailHeader(content: content)
            Group {
                StationSign(detail: content.detail, product: content.product)
                // Without a price here the chart would only show the area line.
                if let chart = content.chart, content.detail.price != nil {
                    HistoryCard(chart: chart, provinceName: content.station.address.province, compact: compact,
                                onRetry: onRetryHistory)
                        .id([chart.history.stationID.rawValue, String(chart.history.product.rawValue)])
                }
            }
            .padding(.horizontal, Metrics.signMargin - Metrics.screenMargin)
            if let freshness = content.detail.freshness {
                Text("Actualizado \(format.relativeTimeInSentence(freshness.snapshotDate, now: .now))", bundle: .module)
                    .font(.caption)
                    .foregroundStyle(ColorTokens.textSecondary)
            }
        }
        .padding(.top, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
