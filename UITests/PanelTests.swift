import XCTest

/// The glass panels lie over the map, whose pins under them can be neither seen nor touched.
@MainActor
final class PanelTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testPinsUnderTheSidebarAreSilentUntilItsHidden() throws { try checkPins() }

    /// The app's own panel, as on the open Duo and in a narrow iPad window.
    func testPinsUnderOurOwnPanelAreSilentUntilItsHidden() throws { try checkPins(["-FMFakeFold", "YES"]) }

    func testThePanelComesBackWhereItWas() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Only the iPad has a panel over the map")
        let app = openList(["-FMFakeFold", "YES"])
        let panel = app.otherElements["panel"].firstMatch.frame
        let top = try frames(of: "station", in: app).filter(panel.contains)
        app.otherElements["panel"].firstMatch.swipeUp()
        sleep(2)
        let scrolled = try frames(of: "station", in: app).filter(panel.contains)
        XCTAssertNotEqual(scrolled, top, "The list didn't scroll")
        app.buttons["Ocultar lista"].tap()
        app.buttons["Mostrar lista"].tap()
        sleep(2)
        XCTAssertEqual(try frames(of: "station", in: app).filter(panel.contains), scrolled)
    }

    /// VoiceOver says what's under the finger, and with one over the panel that was the map.
    func testAFingerOnOurOwnPanelFindsTheListAndNotTheMap() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Only the iPad has a panel over the map")
        defer { XCUIDevice.shared.orientation = .portrait }
        for (orientation, arguments) in [(UIDeviceOrientation.portrait, []), (.landscapeLeft, ["-FMFakeFoldAcross", "YES"])] {
            XCUIDevice.shared.orientation = orientation
            let app = openList(["-FMFakeFold", "YES"] + arguments)
            for button in ["Ajustes", "sign"] {
                XCTAssertTrue(app.buttons[button].firstMatch.isHittable, "\(button) isn't found \(arguments)")
            }
        }
    }

    private func checkPins(_ arguments: [String] = []) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Only the iPad has a panel over the map")
        let app = launch(arguments)
        XCTAssertTrue(app.buttons["pin"].firstMatch.waitForExistence(timeout: 30), "No pins on the map")
        let panel = app.otherElements["panel"].firstMatch.frame
        XCTAssertTrue(app.maps.firstMatch.frame.contains(CGPoint(x: panel.midX, y: panel.midY)), "The map stops beside the panel")
        XCTAssertFalse(try frames(of: "pin", in: app).contains { panel.contains($0.center) }, "VoiceOver reads pins under the panel")
        app.buttons["Ocultar lista"].tap()
        sleep(2)
        XCTAssertTrue(try frames(of: "pin", in: app).contains { panel.contains($0.center) }, "No pins where the panel was")
        // The app remembers it: whoever opens it next would find no panel.
        app.buttons["Mostrar lista"].tap()
    }

    /// Everything VoiceOver can reach with that identifier, from one snapshot: asking for them one by
    /// one takes minutes.
    private func frames(of identifier: String, in app: XCUIApplication) throws -> [CGRect] {
        func frames(under element: any XCUIElementSnapshot) -> [CGRect] {
            (element.identifier == identifier ? [element.frame] : []) + element.children.flatMap(frames)
        }
        return try frames(under: app.snapshot())
    }
}

private extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}
