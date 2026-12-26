import XCTest

@MainActor
extension XCTestCase {
    /// Launches the app in Spanish on Gasolineras, past the welcome, with the iPad's panel open.
    func launch(_ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-FMSkipOnboarding", "YES", "-FMInitialTab", "list", "-isPanelCollapsed", "NO",
                               "-AppleLanguages", "(es)"] + arguments
        app.launch()
        return app
    }

    /// Launches on the list and waits for its stations. The first fix and the first prices take a while.
    func openList(_ arguments: [String] = []) -> XCUIApplication {
        let app = launch(arguments)
        XCTAssertTrue(app.buttons["station"].firstMatch.waitForExistence(timeout: 30), "No stations in the list")
        return app
    }
}
