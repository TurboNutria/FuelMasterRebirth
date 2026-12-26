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

    /// The iPad gives the preview less room than it asked for, and cut what didn't fit.
    func testThePreviewOfAHeldStationIsWhole() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        checkPreview()
    }

    /// The iPhone does too, once it's taller than about two thirds of the screen.
    func testThePreviewIsWholeWithLargestText() {
        checkPreview(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
    }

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
        let remove = app.buttons["Quitar"]
        // Once more if it's lost: on a busy Mac a swipe now and then reaches the iPad cut short, on any row.
        for _ in 1...2 where !remove.exists {
            sign.swipeLeft()
            _ = remove.waitForExistence(timeout: 5)
        }
        XCTAssertTrue(remove.exists)
    }

    /// Rows fade out under the bar, and a tap between its two pieces of glass would open one unseen.
    func testATapBetweenTheBarsPiecesOpensNothing() {
        let app = openList()
        // The first row: rows that have scrolled off are gone from the tree, and any other would change places.
        let bar = app.otherElements["topBar"], row = app.buttons["station"].firstMatch
        let gap = bar.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.5))
        // Again if it stopped short: on a busy Mac the list misses the start of a drag, once 43 pt of it.
        for _ in 1...3 where !row.frame.contains(gap.screenPoint) {
            // Held at the end, so that it stays there.
            row.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0, thenDragTo: bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)),
                       withVelocity: .default, thenHoldForDuration: 0.5)
        }
        XCTAssertTrue(row.frame.contains(gap.screenPoint), "The row at \(row.frame) isn't under \(gap.screenPoint)")
        gap.tap()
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

    private func checkPreview(_ arguments: [String] = []) {
        let app = openList(arguments)
        app.buttons["station"].firstMatch.press(forDuration: 1)
        let preview = app.otherElements["Previsualización"]
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        // It grows into place.
        sleep(1)
        // The page inside it: iOS 27 places that and what's written there off screen, and only the preview on it.
        let room = preview.children(matching: .any).firstMatch.frame
        let written = preview.descendants(matching: .any).allElementsBoundByIndex.filter { !$0.label.isEmpty }
        XCTAssertGreaterThan(written.count, 3)
        for text in written {
            XCTAssertTrue(room.contains(text.frame), "\(text.label) is cut: \(text.frame) in \(room)")
        }
    }
}
