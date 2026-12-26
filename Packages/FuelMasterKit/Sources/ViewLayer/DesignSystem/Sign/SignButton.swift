import DomainLayer
import SwiftUI
import ViewModelLayer

/// A station on a sign: tap to open it, hold for its menu. For VoiceOver it's one element that says
/// everything on it, since the row inside would only say its own part.
struct SignButton<Label: View>: View {
    let summary: StationSummary
    let hours: HoursSummary
    let lift: Lift
    let spokenText: String
    let onOpen: () -> Void
    let onToggleFavorite: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        Button(action: onOpen) {
            label.contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spokenText))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, onOpen)
        .accessibilityIdentifier("sign")
        .stationRowActions(summary.station, isFavorite: summary.isFavorite, onToggleFavorite: onToggleFavorite)
        .stationContextMenu(summary, hours: hours, isFavorite: summary.isFavorite, lift: lift,
                            onToggleFavorite: onToggleFavorite, onOpen: onOpen)
    }
}
