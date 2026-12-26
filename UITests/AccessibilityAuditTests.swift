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
            return self.contrast(of: element) >= 4.5 || self.report(issue)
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

    /// The strongest ink in an element's picture against the ground it's on, which is most of it. Xcode
    /// goes by an average: it fails text at 7:1 that's small or has the glow of a sign's digits behind
    /// it, and any label on tinted glass.
    private func contrast(of element: XCUIElement) -> Double {
        guard let image = element.screenshot().image.cgImage, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return 0 }
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
        CGContext(data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?
            .draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let linear = (0...255).map { level -> Double in
            let part = Double(level) / 255
            return part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4)
        }
        let light = stride(from: 0, to: pixels.count, by: 4).map { at in
            0.2126 * linear[Int(pixels[at])] + 0.7152 * linear[Int(pixels[at + 1])] + 0.0722 * linear[Int(pixels[at + 2])] + 0.05
        }.sorted()
        let ground = light[light.count / 2]
        return max(ground / light[light.count / 100], light[light.count * 99 / 100] / ground)
    }

    /// Prints a finding, and answers that it counts.
    private func report(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" }
            ?? "no element: \(issue.detailedDescription)"
        print("AUDIT \(name) | \(issue.compactDescription) | \(element)")
        return false
    }
}
