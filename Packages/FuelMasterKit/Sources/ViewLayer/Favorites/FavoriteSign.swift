import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// The cheapest favourite as a lit sign, with the change since yesterday and the full tank. It takes
/// the place of the station's row, so it opens and is held like one.
struct FavoriteSign: View {
    let best: BestFavorite
    let row: FavoriteRow
    let onOpen: () -> Void
    let onRemove: () -> Void

    @Environment(\.displayFormat) private var format
    @Environment(\.isInPanel) private var isInPanel

    var body: some View {
        // A station with a price always has its hours too.
        if let hours = row.hours {
            SignButton(summary: best.summary, hours: hours, lift: .sign, spokenText: spokenText(hours),
                       onOpen: onOpen, onToggleFavorite: onRemove) {
                VStack(alignment: .leading, spacing: 0) {
                    // The panel has less room, and there it's plain enough what this is.
                    if !isInPanel {
                        Text(verbatim: caption)
                            .font(.footnote)
                            .foregroundStyle(ColorTokens.signSecondary)
                    }
                    StationRow(best.summary, hours: hours, showsFavoriteStar: false, showsPrice: false, logoSize: 28)
                    SignPrice(best.summary.price, level: best.summary.level, size: isInPanel ? 64 : 96) {
                        if let change = row.change, change.direction != .same { ChangeLabel(change: change) }
                    }
                    .padding(.top, 10)
                    if let tank {
                        Text(verbatim: tank)
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(ColorTokens.signSecondary)
                            .padding(.top, 12)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .signPadding()
            }
            .signPanel()
        }
    }

    private var caption: String { String(localized: "La más barata", bundle: .module) }

    private var tank: String? {
        guard let cost = best.fuelCost else { return nil }
        return String(localized: "Depósito lleno (\(format.quantity(cost.quantity, unit: cost.unit))): \(format.money(cost.amount))",
                      bundle: .module)
    }

    private func spokenText(_ hours: HoursSummary) -> String {
        let sentence = StationSpeech.sentence(best.summary, caption: caption, level: best.summary.level, hours: hours,
                                              change: row.change, street: best.summary.station.address.street, format: format)
        return [sentence, tank].compactMap(\.self).joined(separator: ". ")
    }
}
