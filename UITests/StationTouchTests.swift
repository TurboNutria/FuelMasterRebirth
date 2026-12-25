import XCTest

/// Touching a station in the list. UIKit's menu sits on a clear view over the row, which has to keep
/// its touches wherever the row is drawn.
@MainActor
final class StationTouchTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testHoldingARowShowsItsMenu() { checkHolding("station") }
    func testHoldingTheSignShowsItsMenu() { checkHolding("sign") }

    func testTappingTheSignOpensItsStation() {
        let app = openList()
        app.buttons["sign"].firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["directions"].firstMatch.waitForExistence(timeout: 5))
    }

    private func checkHolding(_ identifier: String) {
        let app = openList()
        app.buttons[identifier].firstMatch.press(forDuration: 1)
        XCTAssertTrue(app.buttons["Compartir"].waitForExistence(timeout: 5))
        // The station's page has that button too, so make sure it didn't open.
        XCTAssertFalse(app.descendants(matching: .any)["directions"].firstMatch.exists)
    }
}
