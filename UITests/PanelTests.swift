import XCTest

/// The iPad's glass panel lies over the map, whose pins under it can be neither seen nor touched.
@MainActor
final class PanelTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testPinsUnderTheSidebarAreSilentUntilItsHidden() throws { try checkPins() }

    private func checkPins(_ arguments: [String] = []) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Only the iPad has a panel over the map")
        let app = launch(arguments)
        XCTAssertTrue(app.buttons["pin"].firstMatch.waitForExistence(timeout: 30), "No pins on the map")
        let panel = app.otherElements["panel"].firstMatch.frame
        XCTAssertFalse(try pins(in: app).contains { panel.contains($0) }, "VoiceOver reads pins under the panel")
        app.buttons["Ocultar lista"].tap()
        sleep(2)
        XCTAssertTrue(try pins(in: app).contains { panel.contains($0) }, "No pins where the panel was")
        // The app remembers it: whoever opens it next would find no panel.
        app.buttons["Mostrar lista"].tap()
    }

    /// The centre of every pin VoiceOver can reach, from one snapshot: asking for them one by one
    /// takes minutes.
    private func pins(in app: XCUIApplication) throws -> [CGPoint] {
        func pins(under element: any XCUIElementSnapshot) -> [CGPoint] {
            let own = element.identifier == "pin" ? [CGPoint(x: element.frame.midX, y: element.frame.midY)] : []
            return own + element.children.flatMap(pins)
        }
        return try pins(under: app.snapshot())
    }
}
