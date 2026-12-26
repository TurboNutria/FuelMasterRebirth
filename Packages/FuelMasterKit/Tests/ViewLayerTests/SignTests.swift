import DesignTokens
import DomainLayer
import Foundation
import SwiftUI
import Testing
@testable import ViewLayer
@testable import ViewModelLayer

@Suite("Lit signs") @MainActor
struct SignTests {
    @Test(arguments: [ColorScheme.light, .dark])
    func everythingWrittenOnASignReads(scheme: ColorScheme) {
        for ink in [ColorTokens.signText, ColorTokens.signSecondary, ColorTokens.signAmber, ColorTokens.signGreen, ColorTokens.signRed] {
            #expect(contrast(ink.luminance(in: scheme), ColorTokens.sign.luminance(in: scheme)) >= 4.5)
        }
    }

    @Test(arguments: Product.allCases, [ColorScheme.light, .dark])
    func fuelTagsRead(product: Product, scheme: ColorScheme) {
        let look = FuelTag.look(for: product), color = look.color.luminance(in: scheme)
        let other = look.outlined ? ColorTokens.sign : look.label
        #expect(contrast(color, other.luminance(in: scheme)) >= 4.5)
    }

    @Test func aPriceIsSpokenWithItsLevelThenItsGap() {
        let format = DisplayFormat(locale: Locale(identifier: "es_ES")), gap = Decimal(string: "0.065")!
        let price = Price(amount: Decimal(string: "1.439")!, product: .diesel)
        let spoken = StationSpeech.price(price, level: .cheap, belowAverage: gap, format: format)
        #expect(inOrder(["1,439", PriceLevel.cheap.spokenName, GapLine.text(gap, format: format)], in: spoken))
        #expect(!StationSpeech.price(price, level: nil, belowAverage: nil, format: format).contains(PriceLevel.cheap.spokenName))
    }

    @Test func aStationIsSpokenInTheOrderItsReadOnTheSign() {
        let summary = SampleData.summaries[0], format = DisplayFormat(locale: Locale(identifier: "es_ES")), gap = Decimal(string: "0.065")!
        let hours = HoursText.summary(for: summary.station.hours, status: summary.openingStatus, at: SampleData.now, format: format)
        let spoken = StationSpeech.sentence(summary, caption: "La más barata", level: .cheap, hours: hours, belowAverage: gap,
                                            street: summary.station.address.street, format: format)
        #expect(inOrder(["La más barata", "Ballenoil", "1,859", PriceLevel.cheap.spokenName, GapLine.text(gap, format: format),
                         HoursLabel(hours).spokenText, format.distance(meters: 1400), "Ronda de Segovia"], in: spoken))
    }

    /// A name and a street of any length take the lines they need, in both layouts of a row. The Mac doesn't
    /// enlarge the text, so they're made longer instead.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func longNamesAndStreetsAreWhole(size: DynamicTypeSize) {
        let name = "Gasolinera Villarejo de Salvanés ", street = "Paseo de Santa María de la Cabeza "
        for sign in [listSign, favouritesSign] {
            #expect(height(of: sign(String(repeating: name, count: 8), street), size) >
                    height(of: sign(String(repeating: name, count: 4), street), size))
            #expect(height(of: sign(name, String(repeating: street, count: 8)), size) >
                    height(of: sign(name, String(repeating: street, count: 4)), size))
        }
    }

    private func height(of sign: some View, _ size: DynamicTypeSize) -> CGFloat {
        NSHostingView(rootView: sign.environment(\.dynamicTypeSize, size).frame(width: 300)).fittingSize.height
    }

    private func listSign(name: String, street: String) -> AnyView {
        let summary = station(name, street)
        let sign = CheapestSign(price: summary.price, stations: [StationListRow(summary: summary, hours: hours(of: summary), provinceAverage: nil)],
                                more: [], belowAverage: nil, level: nil)
        return AnyView(CheapestSignView(sign: sign, isOpened: false, onOpenRest: {}, onSelect: { _ in }, onToggleFavorite: { _ in }))
    }

    private func favouritesSign(name: String, street: String) -> AnyView {
        let summary = station(name, street)
        let entry = FavoriteEntry(stationID: summary.id, provinceID: summary.station.provinceID, order: 0)
        return AnyView(FavoriteSign(best: BestFavorite(summary: summary, fuelCost: nil),
                                    row: FavoriteRow(item: FavoriteSummary(entry: entry, station: summary.station, summary: summary, change: nil),
                                                     hours: hours(of: summary)), onOpen: {}, onRemove: {}))
    }

    private func hours(of summary: StationSummary) -> HoursSummary {
        HoursText.summary(for: summary.station.hours, status: summary.openingStatus, at: SampleData.now, format: DisplayFormat())
    }

    /// The first sample under another name and street.
    private func station(_ name: String, _ street: String) -> StationSummary {
        let sample = SampleData.summaries[0], old = sample.station
        let address = Address(street: street, postcode: old.address.postcode, locality: old.address.locality,
                              municipality: old.address.municipality, province: old.address.province)
        let station = Station(id: old.id, name: name, address: address, coordinate: old.coordinate, roadSide: old.roadSide,
                              hours: old.hours, provinceID: old.provinceID, municipalityID: old.municipalityID, prices: old.prices)
        return StationSummary(station: station, price: sample.price, level: sample.level, distance: sample.distance,
                              openingStatus: sample.openingStatus, isFavorite: sample.isFavorite)
    }
}

/// Each part comes after the one before it.
func inOrder(_ parts: [String], in text: String) -> Bool {
    var rest = text[...]
    return parts.allSatisfy { part in
        guard let range = rest.range(of: part) else { return false }
        rest = rest[range.upperBound...]
        return true
    }
}
