import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// Gasolineras sorted by price, as the forecourt board: each price once in the left column, and
/// the stations selling at it beside it. Long bands fold after four, with "4 más" to open them.
struct PriceBoard: View {
    let bands: [PriceBand<StationListRow>]
    /// A price that was already opened on the sign, so its band doesn't fold again.
    let unfolded: Decimal?
    let onSelect: (StationID) -> Void
    let onToggleFavorite: (StationSummary) -> Void

    @State private var expanded: Set<Decimal> = []

    /// Wide enough for "1,449" at the board size; grows with Dynamic Type.
    @ScaledMetric(relativeTo: .largeTitle) private var priceColumn: CGFloat = 84

    /// A band shows every row up to this many; past it, the first four and a button.
    private static let foldAbove = 5
    private static let foldedCount = 4

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(bands) { band in
                HStack(alignment: .top, spacing: 14) {
                    BoardPrice(amount: band.price, level: band.items.first?.summary.level)
                        .frame(width: priceColumn, alignment: .leading)
                        .padding(.top, 4)
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(visibleRows(of: band)) { row in
                            rowButton(row)
                        }
                        if hiddenCount(of: band) > 0 {
                            Button {
                                withAnimation(.snappy) { _ = expanded.insert(band.price) }
                            } label: {
                                Text("\(hiddenCount(of: band)) más", bundle: .module,
                                     comment: "Price board: opens the rest of a band")
                                    .font(.subheadline.weight(.medium))
                                    // The whole 44 × 44 pt is the button, not just the words.
                                    .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.tint)
                            .padding(.leading, 38)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 12)
                if band.id != bands.last?.id {
                    RowSeparator()
                }
            }
        }
    }

    private func rowButton(_ row: StationListRow) -> some View {
        Button {
            onSelect(row.id)
        } label: {
            StationRow(row.summary, hours: row.hours, showsPrice: false, logoSize: 26)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("station")
        .stationRowActions(row.summary.station, isFavorite: row.summary.isFavorite) {
            onToggleFavorite(row.summary)
        }
        .stationContextMenu(row.summary, hours: row.hours, isFavorite: row.summary.isFavorite,
                            onToggleFavorite: { onToggleFavorite(row.summary) },
                            onOpen: { onSelect(row.id) })
    }

    private func visibleRows(of band: PriceBand<StationListRow>) -> [StationListRow] {
        hiddenCount(of: band) > 0 ? Array(band.items.prefix(Self.foldedCount)) : band.items
    }

    private func hiddenCount(of band: PriceBand<StationListRow>) -> Int {
        guard band.items.count > Self.foldAbove, band.price != unfolded, !expanded.contains(band.price) else { return 0 }
        return band.items.count - Self.foldedCount
    }
}
