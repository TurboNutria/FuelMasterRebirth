import SwiftUI
import Testing
@testable import ViewLayer

@Suite("Bars that stay") @MainActor
struct TopBarTests {
    /// The low ones are iPhones held sideways, Plus and Pro Max too.
    @Test(arguments: [(UserInterfaceSizeClass.regular, DynamicTypeSize.xxxLarge, true), (.compact, .large, false),
                      (.regular, .accessibility1, false)])
    func theBarStaysWhereTheresRoomForIt(height: UserInterfaceSizeClass, size: DynamicTypeSize, stays: Bool) {
        var environment = EnvironmentValues()
        environment.verticalSizeClass = height
        environment.dynamicTypeSize = size
        #expect(environment.keepsTopBar == stays)
    }

    @Test func whatScrollsIsGoneAtTheTopAndWholeALittleBelow() throws {
        let page = try drawn(Color.blue.fadesAtTop().background(.red))
        #expect(page(0).red > 0.9)
        #expect(page(13).blue > 0.9)
    }

    /// The welcome's lists are narrower than its page on an iPad: one of their own showed as a column.
    @Test func aListOfPlatesDrawsNoPageOfItsOwn() throws {
        #expect(try drawn(SettingsList {}.background(.red))(50).red > 0.9)
    }

    /// A 40 × 100 pt view as drawn, by how far down it.
    private func drawn(_ view: some View) throws -> (Int) -> (red: CGFloat, blue: CGFloat) {
        let host = NSHostingView(rootView: view.frame(width: 40, height: 100))
        host.frame.size = CGSize(width: 40, height: 100)
        let picture = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: picture)
        return { y in
            let scale = picture.pixelsHigh / 100
            let color = picture.colorAt(x: 20 * scale, y: y * scale)?.usingColorSpace(.sRGB)
            return (color?.redComponent ?? 0, color?.blueComponent ?? 0)
        }
    }
}
