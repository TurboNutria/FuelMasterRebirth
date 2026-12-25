import SwiftUI
import Testing
@testable import ViewLayer

@Suite("When pages are shaded")
struct ShadingTests {
    @Test func theyreFlatWithReduceTransparencyOrIncreaseContrast() {
        #expect(EnvironmentValues().isShaded)
        var lessTransparent = EnvironmentValues()
        lessTransparent._accessibilityReduceTransparency = true
        #expect(!lessTransparent.isShaded)
        var moreContrast = EnvironmentValues()
        moreContrast._colorSchemeContrast = .increased
        #expect(!moreContrast.isShaded)
    }
}
