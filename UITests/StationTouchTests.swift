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

    /// The cheapest favourite has no row of its own, so its sign is what's swiped away.
    func testSwipingAFavouritesSignOffersToRemoveIt() {
        let app = launch(["-FMInitialTab", "favorites", "-FMSeedFavorites", "3213,2909"])
        let sign = app.buttons["sign"].firstMatch
        XCTAssertTrue(sign.waitForExistence(timeout: 30), "No sign in Favoritos")
        sign.swipeLeft()
        XCTAssertTrue(app.buttons["Quitar"].waitForExistence(timeout: 5))
    }

    /// Rows fade out under the bar, and a tap between its two pieces of glass would open one unseen.
    func testATapBetweenTheBarsPiecesOpensNothing() {
        let app = openList()
        app.swipeUp()
        app.otherElements["topBar"].coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.5)).tap()
        XCTAssertFalse(app.descendants(matching: .any)["directions"].firstMatch.waitForExistence(timeout: 2))
    }

    /// The whole field, whose glass lights up wherever it's touched, and not only its line of text.
    func testTappingTheEdgeOfTheSearchFieldStartsTyping() {
        let field = launch(["-FMInitialTab", "search"]).textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap()
        // Fails by itself when the field hasn't taken the keyboard.
        field.typeText("c")
    }

    private func checkHolding(_ identifier: String) {
        let app = openList()
        app.buttons[identifier].firstMatch.press(forDuration: 1)
        XCTAssertTrue(app.buttons["Compartir"].waitForExistence(timeout: 5))
        // The station's page has that button too, so make sure it didn't open.
        XCTAssertFalse(app.descendants(matching: .any)["directions"].firstMatch.exists)
    }
}
