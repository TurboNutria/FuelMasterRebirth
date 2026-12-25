import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// The cheapest price nearby as a lit sign, at the top of Gasolineras: its one station or, when
/// several share the price, each of them under it.
struct CheapestSignView: View {
    let sign: CheapestSign
    /// Whether the board already shows the stations that don't fit here.
    let isOpened: Bool
    let onOpenRest: () -> Void
    let onSelect: (StationID) -> Void
    let onToggleFavorite: (StationSummary) -> Void

    @Environment(\.displayFormat) private var format
    @Environment(\.isInPanel) private var isInPanel
    /// Between the footnote and the subheadline, so that it still fits beside the price.
    @ScaledMetric(relativeTo: .subheadline) private var gapSize: CGFloat = 14

    var body: some View {
        // One panel around both cases: with two, the one that leaves would put out the other's light.
        VStack(spacing: 0) {
            if let only = sign.stations.first, !isShared {
                button(only, lift: .sign) {
                    VStack(alignment: .leading, spacing: 0) {
                        price
                        row(only)
                    }
                    .padding(.bottom, -Self.rowPadding)
                    .signPadding()
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    price
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text(verbatim: "\(caption). \(spokenPrice)"))
                        .accessibilityAddTraits(.isHeader)
                    ForEach(sign.stations) { station in
                        button(station, lift: .onSign) { row(station) }
                    }
                    if !sign.more.isEmpty, !isOpened { rest }
                }
                .padding(.bottom, -Self.rowPadding)
                .signPadding()
            }
        }
        .signPanel()
    }

    /// What a row brings of its own above and below, which the sign's spacing already counts.
    private static let rowPadding: CGFloat = 8

    private var price: some View {
        VStack(alignment: .leading, spacing: 6) {
            // The panel has less room, and there it's plain enough what this is.
            if !isInPanel {
                Text(verbatim: caption)
                    .font(.footnote)
                    .foregroundStyle(ColorTokens.signSecondary)
            }
            SignPrice(sign.price, level: sign.level, size: isInPanel ? 64 : 76) {
                GapLine(belowAverage: sign.belowAverage).font(.system(size: gapSize, weight: .medium))
            }
        }
        .padding(.bottom, 12 - Self.rowPadding)
    }

    private var isShared: Bool { sign.stations.count > 1 }

    private var caption: String {
        guard isShared else { return String(localized: "La más barata", bundle: .module) }
        return String(localized: "Las más baratas", bundle: .module, comment: "Above the sign, when several stations share the cheapest price")
    }

    private func row(_ station: StationListRow) -> some View {
        StationRow(station.summary, hours: station.hours, showsPrice: false, logoSize: 36)
    }

    private func button(_ station: StationListRow, lift: Lift, @ViewBuilder label: () -> some View) -> some View {
        Button {
            onSelect(station.id)
        } label: {
            label().contentShape(.rect)
        }
        .buttonStyle(.plain)
        // One element, with the whole sign's sentence: the row inside would add its own shorter one.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spokenText(station)))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onSelect(station.id) }
        .accessibilityIdentifier("sign")
        .stationRowActions(station.summary.station, isFavorite: station.summary.isFavorite) {
            onToggleFavorite(station.summary)
        }
        .stationContextMenu(station.summary, hours: station.hours, isFavorite: station.summary.isFavorite, lift: lift,
                            onToggleFavorite: { onToggleFavorite(station.summary) },
                            onOpen: { onSelect(station.id) })
    }

    /// Said once over the stations that share it, instead of the caption and the gap in each one.
    private var spokenPrice: String {
        StationSpeech.price(sign.price, level: sign.level, belowAverage: sign.belowAverage, format: format)
    }

    private func spokenText(_ station: StationListRow) -> String {
        StationSpeech.sentence(station.summary, caption: isShared ? nil : caption, level: station.provinceLevel,
                               hours: station.hours, belowAverage: isShared ? nil : station.belowAverage,
                               street: station.summary.station.address.street,
                               isFavorite: station.summary.isFavorite, format: format)
    }

    private var rest: some View {
        Button(action: onOpenRest) {
            Text("\(sign.more.count) más", bundle: .module, comment: "Price board: opens the rest of a band")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(ColorTokens.signAmber)
                // The whole 44 × 44 pt is the button, not just the words.
                .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // In line with the names.
        .padding(.leading, 48)
    }
}
