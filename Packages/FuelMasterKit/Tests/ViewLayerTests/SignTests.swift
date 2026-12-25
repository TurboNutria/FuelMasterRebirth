import DesignTokens
import DomainLayer
import Foundation
import SwiftUI
import Testing
@testable import ViewLayer
import ViewModelLayer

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
