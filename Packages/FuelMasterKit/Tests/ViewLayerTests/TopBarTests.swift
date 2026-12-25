import SwiftUI
import Testing
@testable import ViewLayer
import ViewModelLayer

@Suite("Bars that stay") @MainActor
struct TopBarTests {
    @Test(arguments: [(LayoutMode.tabs, DynamicTypeSize.xxxLarge, true), (.split, .large, true),
                      (.sideBySide, .large, false), (.tabs, .accessibility1, false)])
    func theBarStaysWhereTheresRoomForIt(mode: LayoutMode, size: DynamicTypeSize, stays: Bool) {
        #expect(AppRouter(layoutMode: mode).keepsTopBar(at: size) == stays)
    }
}
