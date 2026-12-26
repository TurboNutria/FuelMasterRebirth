import XCTest

/// The welcome, shown until it's done.
@MainActor
final class WelcomeTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// The other steps have titles of their own; this list's sits in the system's bar.
    func testTheProvinceListOpensAndScrollsWithItsTitle() {
        let app = launch(["-FMSkipOnboarding", "NO", "-FMResetOnboarding", "YES"])
        for step in ["Empezar", "Siguiente", "Elegir provincia"] {
            XCTAssertTrue(app.buttons[step].firstMatch.waitForExistence(timeout: 30), "No \"\(step)\"")
            app.buttons[step].firstMatch.tap()
        }
        XCTAssertTrue(app.buttons["Albacete"].waitForExistence(timeout: 10), "No provinces")
        let title = app.navigationBars.staticTexts["Provincia"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 3), "The list opens without its title")
        let height = title.frame.midY
        app.swipeDown()
        XCTAssertTrue(title.waitForExistence(timeout: 3), "Pulled down, the list has no title")
        XCTAssertEqual(title.frame.midY, height, accuracy: 1, "The title moved")
    }
}
