import DomainLayer
import Testing
import ViewModelLayer

@Suite("Readable custom accent")
struct ReadableColorTests {
    let lightCell = CustomColor(hex: 0xF2F2F2)
    let darkCell = CustomColor(hex: 0x323236)

    @Test func hexRoundTrips() {
        #expect(CustomColor(hex: 0xA84B00).hex == 0xA84B00)
        #expect(CustomColor(hex: 0x000000).hex == 0x000000)
        #expect(CustomColor(hex: 0xFFFFFF).hex == 0xFFFFFF)
    }

    @Test func contrastMatchesWCAG() {
        let ratio = CustomColor(hex: 0x000000).contrast(with: CustomColor(hex: 0xFFFFFF))
        #expect(abs(ratio - 21) < 0.01)
        #expect(abs(CustomColor(hex: 0x777777).contrast(with: CustomColor(hex: 0xFFFFFF)) - 4.48) < 0.01)
    }

    /// A pale yellow is darkened enough to read on the light page...
    @Test func paleColoursDarkenOnLightPages() {
        let tint = CustomColor(hex: 0xFFE066).readable(on: lightCell)
        #expect(tint.contrast(with: lightCell) >= 4.5)
        #expect(tint.relativeLuminance < CustomColor(hex: 0xFFE066).relativeLuminance)
    }

    /// ...and a navy is lightened on the dark one.
    @Test func darkColoursLightenOnDarkPages() {
        let navy = CustomColor(hex: 0x1A2A5A)
        let tint = navy.readable(on: darkCell)
        #expect(tint.contrast(with: darkCell) >= 4.5)
        #expect(tint.relativeLuminance > navy.relativeLuminance)
        #expect(navy.readable(on: darkCell, ratio: 7).contrast(with: darkCell) >= 7)
    }

    /// A colour that already reads keeps its exact shade.
    @Test func readableColoursAreUnchanged() {
        let blue = CustomColor(hex: 0x0B63C4)
        #expect(blue.readable(on: lightCell) == blue)
    }
}
