import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// One station in Gasolineras, Favoritos and Buscar: logo, name (+ star), hours · distance ·
/// street, and the price chip. VoiceOver reads it as one sentence (canvas: Accesibilidad).
/// At accessibility text sizes the row stacks into one column.
public struct StationRow: View {
    let summary: StationSummary
    let hours: HoursSummary
    /// Favoritos: today against yesterday, under the chip ("↓ 0,020 €", "= igual").
    let change: PriceChange?
    /// Buscar: what to highlight, and where.
    let highlight: SearchHighlight?
    /// Off in Favoritos, where every row is one.
    let showsFavoriteStar: Bool
    /// Off on the price board, where the band's price stands for every row in it.
    let showsPrice: Bool
    let logoSize: CGFloat

    @Environment(\.displayFormat) private var format
    @Environment(\.accentColors) private var accent
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(_ summary: StationSummary, hours: HoursSummary, change: PriceChange? = nil,
                highlight: SearchHighlight? = nil, showsFavoriteStar: Bool = true,
                showsPrice: Bool = true, logoSize: CGFloat = 36) {
        self.summary = summary
        self.hours = hours
        self.change = change
        self.highlight = highlight
        self.showsFavoriteStar = showsFavoriteStar
        self.showsPrice = showsPrice
        self.logoSize = logoSize
    }

    public var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        BoardPrice(amount: summary.price.amount, level: summary.level, size: Metrics.rowPrice)
                        if let visibleChange { ChangeLabel(change: visibleChange) }
                    }
                    title
                    HoursLabel(hours)
                    if let distance { Text(distance) }
                    Text(place(separated: false)).foregroundStyle(ColorTokens.textSecondary)
                }
                .font(.rowDetail)
                .foregroundStyle(ColorTokens.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: showsPrice ? 16 : 12) {
                    StationLogo(brand: summary.station.brand, size: logoSize)
                        .padding(.trailing, showsPrice ? -4 : 0)
                    VStack(alignment: .leading, spacing: 4) {
                        title
                        detailLine
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if showsPrice {
                        VStack(alignment: .trailing, spacing: 4) {
                            BoardPrice(amount: summary.price.amount, level: summary.level, size: Metrics.rowPrice)
                            if let visibleChange { ChangeLabel(change: visibleChange) }
                        }
                    }
                }
            }
        }
        .padding(.vertical, showsPrice ? 12 : 8)
        .frame(minHeight: showsPrice ? 60 : 48)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenText)
        .accessibilityAddTraits(.isButton)
    }

    private var title: some View {
        HStack(spacing: 4) {
            Text(highlighted(summary.station.name, when: .name))
                .font(.rowTitle)
                .foregroundStyle(ColorTokens.textPrimary)
                .lineLimit(2)
            if summary.isFavorite, showsFavoriteStar {
                Image(systemName: "star.fill")
                    .font(.caption)
                    // The tint, not the fill: the light orange fill is under 3:1 on the page.
                    .foregroundStyle(accent.tint)
            }
        }
    }

    /// Always "hours · distance" first, then the street: on the same line when it fits, otherwise
    /// on its own line below, wrapping rather than being cut to a few letters. When even
    /// "hours · distance" is too wide (12-hour ranges in a narrow panel), the distance moves down
    /// to the street's line; before, the row overflowed the panel (iPad QA, 2026-11-20).
    private var detailLine: some View {
        ViewThatFits(in: .horizontal) {
            // Ideal widths, not a line limit: ViewThatFits drops to two lines before anything is cut.
            HStack(spacing: 0) {
                hoursAndDistance
                Text(place(separated: true)).fixedSize()
            }
            // Only the first line decides; the street below always wraps.
            VStack(alignment: .leading, spacing: 4) {
                hoursAndDistance
                wrapping(place(separated: false))
            }
            // The last choice is used even when it doesn't fit, so nothing here is fixed wide.
            VStack(alignment: .leading, spacing: 4) {
                HoursLabel(hours)
                wrapping(distanceAndPlace)
            }
        }
        .font(.rowDetail)
        .foregroundStyle(ColorTokens.textSecondary)
    }

    private var hoursAndDistance: some View {
        HStack(spacing: 0) {
            HoursLabel(hours)
            if let distance {
                Text(verbatim: " · \(distance)").monospacedDigit()
            }
        }
        .fixedSize()
    }

    /// The street, or "28005 Madrid" with the match highlighted when a search matched the place.
    private func place(separated: Bool) -> AttributedString {
        let address = summary.station.address
        let separator = AttributedString(separated ? " · " : "")
        switch highlight?.match {
        case .locality, .postcode:
            return separator + highlighted("\(address.postcode) \(address.locality)", when: highlight!.match)
        case .name, nil:
            return separator + AttributedString(address.street)
        }
    }

    /// Text that wraps to the width it's given and asks for none of its own, so ViewThatFits
    /// doesn't count its unwrapped length.
    private func wrapping(_ text: AttributedString) -> some View {
        Text(text)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: .leading)
    }

    /// "1,5 km · Calle Mayor, 3", for the narrowest layout of the detail line.
    private var distanceAndPlace: AttributedString {
        guard let distance else { return place(separated: false) }
        return AttributedString(distance) + place(separated: true)
    }

    private func highlighted(_ text: String, when match: SearchMatch) -> AttributedString {
        var attributed = AttributedString(text)
        guard let highlight, highlight.match == match,
              let range = attributed.range(of: highlight.text, options: [.caseInsensitive, .diacriticInsensitive]) else {
            return attributed
        }
        attributed[range].backgroundColor = accent.fill.opacity(0.25)
        attributed[range].foregroundColor = ColorTokens.textPrimary
        return attributed
    }

    /// Only a real change shows under the chip; "same as yesterday" stays out of sight.
    private var visibleChange: PriceChange? {
        guard let change, change.direction != .same else { return nil }
        return change
    }

    private var distance: String? {
        summary.distance.map { format.distance(meters: $0) }
    }

    /// «Ballenoil. Diésel, 1,859 euros, barata. Abierta 24 horas. A 1,4 kilómetros.»
    private var spokenText: String {
        let product = String(localized: summary.price.product.displayName)
        let price = format.priceWithCurrency(summary.price.amount)
        var parts = [
            summary.station.name,
            String(localized: "\(product), \(price), \(summary.level.spokenName)", bundle: .module,
                   comment: "Row: product, price, level"),
            HoursLabel(hours).spokenText,
        ]
        if let distance { parts.append(String(localized: "A \(distance)", bundle: .module, comment: "Distance from you")) }
        if let change { parts.append(ChangeLabel(change: change).spokenText) }
        if summary.isFavorite, showsFavoriteStar { parts.append(String(localized: "Favorita", bundle: .module)) }
        return parts.joined(separator: ". ")
    }
}

/// What Buscar highlights in a row: the typed text, in the name or in the place.
public struct SearchHighlight: Sendable, Equatable {
    public let text: String
    public let match: SearchMatch

    public init(text: String, match: SearchMatch) {
        self.text = text
        self.match = match
    }
}

extension View {
    /// The row's VoiceOver actions (canvas: Accesibilidad): favourite and directions.
    func stationRowActions(_ station: Station, isFavorite: Bool, onToggleFavorite: @escaping () -> Void) -> some View {
        self
            .accessibilityAction(named: isFavorite ? Text("Quitar de favoritos", bundle: .module)
                                                   : Text("Añadir a favoritos", bundle: .module),
                                 onToggleFavorite)
            .accessibilityAction(named: Text("Cómo llegar", bundle: .module)) { station.openDirections() }
    }
}

/// The hairline between rows, on the page and on signs: one device pixel.
struct RowSeparator: View {
    @Environment(\.displayScale) private var displayScale
    @Environment(\.isOnSign) private var isOnSign

    var body: some View {
        Rectangle()
            .fill(isOnSign ? ColorTokens.signSeparator : ColorTokens.separator)
            .frame(height: 1 / displayScale)
    }
}
