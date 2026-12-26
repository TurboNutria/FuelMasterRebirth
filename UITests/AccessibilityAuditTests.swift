import XCTest

/// Xcode's accessibility audit on every main screen (Bear note 06, "Testing strategy"). Each test
/// opens one screen through the DEBUG launch arguments, so no taps are needed.
@MainActor
final class AccessibilityAuditTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    /// The controls over the map stop at the largest standard text size on purpose (as in Maps),
    /// with the large content viewer instead.
    func testMap() throws { try audit(["-FMInitialTab", "map"], allowsUnlabelledText: true, capsTextSize: true) }
    func testStations() throws { try audit(["-FMInitialTab", "list"]) }
    func testFavorites() throws { try audit(["-FMInitialTab", "favorites", "-FMSeedFavorites", "3213,2909,4710"]) }
    func testSearch() throws { try audit(["-FMInitialTab", "search", "-FMSearch", "repsol"]) }
    func testSettings() throws { try audit(["-FMInitialTab", "settings"]) }
    func testDetail() throws { try audit(["-FMInitialTab", "list", "-FMSelectStation", "3213"], allowsUnlabelledText: true) }
    /// The welcome screen's sample price pins are decorative and hidden from VoiceOver on purpose.
    func testOnboarding() throws { try audit(["-FMInitialTab", "map"], skipOnboarding: false, allowsUnlabelledText: true) }

    func testStationsWithLargestText() throws {
        try audit(["-FMInitialTab", "list", "-UIPreferredContentSizeCategoryName",
                   "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    func testFavoritesWithLargestText() throws {
        try audit(["-FMInitialTab", "favorites", "-FMSeedFavorites", "3213,2909,4710", "-UIPreferredContentSizeCategoryName",
                   "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    func testDetailWithLargestText() throws {
        try audit(["-FMInitialTab", "list", "-FMSelectStation", "3213", "-UIPreferredContentSizeCategoryName",
                   "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    /// At that size a sign reaches the tab bar, whose glass took on its black under the accent's icon. The
    /// second time, it's the way back from another tab.
    func testTheChosenTabStandsOutWithLargestText() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "Only an iPhone always has a tab bar")
        for (tab, name) in [("list", "Gasolineras"), ("favorites", "Favoritos")] {
            let app = launch(["-FMInitialTab", tab, "-FMSeedFavorites", "3213,2909,4710",
                              "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
            XCTAssertTrue(app.buttons["sign"].firstMatch.waitForExistence(timeout: 30), "No sign in \(name)")
            sleep(2)
            let button = app.tabBars.buttons[name].firstMatch
            XCTAssertGreaterThanOrEqual(contrast(of: button), 3, name)
            app.tabBars.buttons["Ajustes"].firstMatch.tap()
            sleep(1)
            button.tap()
            sleep(2)
            XCTAssertGreaterThanOrEqual(contrast(of: button), 3, "\(name), back from Ajustes")
        }
    }

    /// The page catches the light of its sign. It went out when a station opened, and stayed out on the way
    /// back until the list was scrolled.
    func testThePageIsStillLitAfterAStation() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "An iPad's list lies on glass")
        let app = openList()
        let sign = app.buttons["sign"].firstMatch, window = app.windows.firstMatch
        XCTAssertTrue(sign.waitForExistence(timeout: 30), "No sign")
        sleep(2)
        let beside = CGRect(x: 0, y: sign.frame.midY / window.frame.height, width: 0.03,
                            height: sign.frame.height / 2 / window.frame.height)
        let lit = blue(of: window, in: beside)
        sign.tap()
        XCTAssertTrue(app.buttons["Compartir"].firstMatch.waitForExistence(timeout: 10), "The station didn't open")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(sign.waitForExistence(timeout: 10), "It didn't come back")
        sleep(3)
        XCTAssertEqual(blue(of: window, in: beside), lit, accuracy: 2)
    }

    /// A station's page has the system's bar. Its sign passed under it, and the clock with it: black on
    /// black for a moment, then over the sign's own text.
    func testAStationsSignIsGoneByTheBar() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "Only on an iPhone does the page scroll that far")
        let app = launch(["-FMSelectStation", "3213"])
        XCTAssertTrue(app.buttons["Compartir"].firstMatch.waitForExistence(timeout: 30), "The station didn't open")
        sleep(3)
        let bar = app.navigationBars.firstMatch
        let page = ground(in: light(of: bar))
        app.swipeUp()
        sleep(2)
        XCTAssertEqual(ground(in: light(of: bar)), page, accuracy: 0.1, "Behind the bar there's more than the page")
    }

    /// On an iPhone sideways the sign rests behind the bottom bar, whose glass turns nearly black there on
    /// iOS 26.0: the button's dark ink vanished in it.
    func testTheMapButtonStandsOutOverTheSign() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "Only an iPhone sideways is that low")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launch(["-FMSelectStation", "3213"])
        let button = app.buttons["showOnMap"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 30), "The station didn't open")
        sleep(3)
        XCTAssertGreaterThanOrEqual(contrast(of: button), 3)
    }

    /// At the largest text sizes a station's sign reaches the buttons of the iPad's column: its black dulled
    /// "Cómo llegar", and its digits ran behind the words.
    func testTheDirectionsButtonStandsOutOverTheSignWithLargestText() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Only an iPad's column has buttons of its own")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launch(["-FMSelectStation", "13781", "-UIPreferredContentSizeCategoryName",
                          "UICTContentSizeCategoryAccessibilityXXXL"])
        let button = app.buttons["directions"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 30), "The station didn't open")
        sleep(3)
        // The darkest of the ground behind the words, which are about an eighth of this part.
        let words = light(of: button, in: CGRect(x: 0.25, y: 0.1, width: 0.65, height: 0.8))
        XCTAssertGreaterThanOrEqual(words[words.count / 4] / words[words.count / 100], 4.5)
    }

    /// On a page too low for its sign, iOS 26 shaded the bottom with the sign's black, right across to the edges.
    func testTheSignLeavesThePageBesideItAlone() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        // An iPhone sideways is that low. On an iPad, the upper half of a turned Duo is.
        let isPhone = UIDevice.current.userInterfaceIdiom == .phone
        let app = launch((isPhone ? [] : ["-FMFakeFold", "YES", "-FMFakeFoldAcross", "YES"]) + ["-FMSelectStation", "3213"])
        assertThePageIsEvenBesideTheSign(in: app, height: isPhone ? 1 : 0.5)
    }

    /// The largest text makes the sign that tall on an upright iPhone.
    func testTheSignLeavesThePageBesideItAloneWithLargestText() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "On an iPad the page's edge isn't the window's")
        let app = launch(["-FMSelectStation", "3213", "-UIPreferredContentSizeCategoryName",
                          "UICTContentSizeCategoryAccessibilityXXXL"])
        assertThePageIsEvenBesideTheSign(in: app)
    }

    // MARK: -

    /// - Parameter allowsUnlabelledText: the map's street names, the chart's axis labels and the
    ///   welcome screen's sample pins are drawn text without elements of their own; the chart is
    ///   one element with a summary and an Audio Graph, and the map pins carry their own labels.
    private func audit(_ arguments: [String], skipOnboarding: Bool = true, allowsUnlabelledText: Bool = false,
                       capsTextSize: Bool = false) throws {
        let app = XCUIApplication()
        // On a flat page: Xcode reports contrast failures on the shaded one that aren't there. Text on
        // that one is held to 4.5:1 by `PageContrastTests`, in the package.
        app.launchArguments = arguments + ["-FMFlatPage", "YES", "-isPanelCollapsed", "NO"]
            + (skipOnboarding ? ["-FMSkipOnboarding", "YES"] : ["-FMResetOnboarding", "YES"])
        app.launch()
        // Wait for the screen itself, not its loading state: a first location fix can take the
        // full 6 s before the list falls back to the province, and the spinner's faded ticks
        // would be audited instead of the rows.
        sleep(2)
        let deadline = Date.now.addingTimeInterval(30)
        while app.activityIndicators.count > 0, Date.now < deadline { sleep(1) }
        sleep(2)
        // On iPad the map is beside every tab, with its street names.
        let allowsUnlabelledText = allowsUnlabelledText || app.maps.firstMatch.exists
        // Rows under the tab bar, or a station's under "Cómo llegar", are read through that glass, and
        // those at the top fade out under the bar there; they're legible once scrolled out, so contrast
        // there is the bar's, not the row's (U9 open finding). The bars' own controls stay audited.
        let bottomBarTop = [app.tabBars.firstMatch, app.descendants(matching: .any)["directions"].firstMatch]
            .filter(\.exists).map(\.frame.minY).min() ?? .infinity
        let topBar = app.otherElements["topBar"].firstMatch
        let topBarBottom = topBar.exists ? topBar.frame.maxY : 0
        // Contrast first and by itself: the other checks change the size of the text, and from then on a
        // finding doesn't say which element it's about.
        try app.performAccessibilityAudit(for: .contrast) { issue in
            guard let element = issue.element else { return self.report(issue) }
            if self.isMapKits(element) { return true }
            if element.identifier != "directions",
               element.frame.maxY > bottomBarTop || (element.frame.minY < topBarBottom && element.frame.maxY > topBarBottom) {
                print("AUDIT UNDER A BAR \(self.name) | \(element.label)")
                return true
            }
            let contrast = self.contrast(of: element)
            guard contrast >= 4.5 else { return self.report(issue) }
            print("AUDIT READS AT \(contrast.formatted(.number.precision(.fractionLength(1)))) \(self.name) | \(element.label)")
            return true
        }
        try app.performAccessibilityAudit(for: .all.subtracting(.contrast)) { issue in
            if let element = issue.element, self.isMapKits(element) { return true }
            if allowsUnlabelledText, issue.auditType == .elementDetection, issue.element == nil { return true }
            // The bottom bar caps its text size; "Cómo llegar" shows the large content viewer instead.
            if issue.auditType == .dynamicType, capsTextSize || issue.element?.identifier == "directions" { return true }
            return self.report(issue)
        }
    }

    /// Map tiles, and the "Legal" link on them, aren't ours to fix.
    private func isMapKits(_ element: XCUIElement) -> Bool {
        element.elementType == .map || (element.elementType == .link && element.label == "Legal")
    }

    /// Waits for the station, whose page takes this much of the window's height from the top, and holds the
    /// page's left edge at the bottom to how light it is halfway down.
    private func assertThePageIsEvenBesideTheSign(in app: XCUIApplication, height: Double = 1) {
        XCTAssertTrue(app.buttons["showOnMap"].firstMatch.waitForExistence(timeout: 30), "The station didn't open")
        sleep(3)
        // The app's own picture comes out turned and half empty when it's sideways.
        let window = app.windows.firstMatch
        let middle = ground(in: light(of: window, in: CGRect(x: 0, y: 0.5 * height, width: 0.03, height: 0.1 * height)))
        let bottom = ground(in: light(of: window, in: CGRect(x: 0, y: 0.88 * height, width: 0.03, height: 0.1 * height)))
        XCTAssertEqual(bottom, middle, accuracy: 0.15)
    }

    /// The strongest ink in an element's picture against the ground it's on, which is most of it. Xcode
    /// goes by an average: it fails text at 7:1 that's small or has the glow of a sign's digits behind
    /// it, and any label on tinted glass.
    private func contrast(of element: XCUIElement) -> Double {
        let light = light(of: element), ground = ground(in: light)
        guard !light.isEmpty else { return 0 }
        return max(ground / light[light.count / 100], light[light.count * 99 / 100] / ground)
    }

    private func ground(in light: [Double]) -> Double { light.isEmpty ? 0 : light[light.count / 2] }

    /// How light each pixel of an element's picture is, as contrast is worked out, from the darkest up.
    /// - Parameter part: which part of the picture, the whole being 1 by 1.
    private func light(of element: XCUIElement, in part: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1)) -> [Double] {
        let pixels = pixels(of: element, in: part)
        let linear = (0...255).map { level -> Double in
            let part = Double(level) / 255
            return part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4)
        }
        return stride(from: 0, to: pixels.count, by: 4).map { at in
            0.2126 * linear[Int(pixels[at])] + 0.7152 * linear[Int(pixels[at + 1])] + 0.0722 * linear[Int(pixels[at + 2])] + 0.05
        }.sorted()
    }

    /// How blue part of an element's picture is on average, up to 255: amber light takes blue away.
    private func blue(of element: XCUIElement, in part: CGRect) -> Double {
        let pixels = pixels(of: element, in: part)
        let sum = stride(from: 2, to: pixels.count, by: 4).reduce(0.0) { $0 + Double(pixels[$1]) }
        return sum / Double(max(1, pixels.count / 4))
    }

    /// An element's picture, or part of it: red, green, blue and alpha of one pixel after another.
    private func pixels(of element: XCUIElement, in part: CGRect) -> [UInt8] {
        let picture = element.screenshot().image
        let width = Int(picture.size.width * part.width * picture.scale)
        let height = Int(picture.size.height * part.height * picture.scale)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = context.data else { return [] }
        // UIKit draws it because it puts the pictures taken sideways the right way up.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: picture.scale, y: -picture.scale)
        UIGraphicsPushContext(context)
        picture.draw(at: CGPoint(x: -part.minX * picture.size.width, y: -part.minY * picture.size.height))
        UIGraphicsPopContext()
        return withExtendedLifetime(context) { Array(UnsafeRawBufferPointer(start: data, count: width * height * 4)) }
    }

    /// Prints a finding, and answers that it counts.
    private func report(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" }
            ?? "no element: \(issue.detailedDescription)"
        print("AUDIT \(name) | \(issue.compactDescription) | \(element)")
        return false
    }
}
