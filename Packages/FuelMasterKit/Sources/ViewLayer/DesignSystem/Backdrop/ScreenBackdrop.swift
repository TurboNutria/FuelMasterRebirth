import DesignTokens
import SwiftUI

extension View {
    /// The page's background, out to its edges. Shaded by the GPU: it's drawn once, then again only
    /// while the page scrolls, a touch moves it (see `movesBackdrop()`) or the look changes. A screen in
    /// a panel draws none, so the panel's glass shows through.
    ///
    /// Flat with Reduce Transparency or Increase Contrast; still with Reduce Motion or in Low Power Mode.
    func screenBackdrop() -> some View { modifier(ScreenBackdrop()) }

    /// A lit forecourt sign: the page's backdrop catches its light.
    func litSign() -> some View { modifier(LitSign()) }
}

private struct ScreenBackdrop: ViewModifier {
    @Environment(\.isInPanel) private var isInPanel
    @Environment(\.isShaded) private var isShaded
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var light = BackdropLight()

    @ViewBuilder func body(content: Content) -> some View {
        if isInPanel {
            content
                #if os(iOS)
                // The stack's own, which is opaque.
                .containerBackground(.clear, for: .navigation)
                #endif
        } else {
            content
                .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, offset in
                    let isStill = reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled
                    light.scroll = isStill ? 0 : offset
                }
                .environment(\.backdropLight, light)
                .background {
                    ZStack {
                        ColorTokens.background
                        if isShaded { Backdrop(light: light) }
                    }
                    .ignoresSafeArea()
                }
        }
    }
}

/// The shaded page itself. The only view that reads the light, so the only one that scrolling updates.
private struct Backdrop: View {
    let light: BackdropLight

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        TouchedFill { [colorScheme] frame, touch in
            Chapa.page(size: frame.size, scroll: light.scroll, isDark: colorScheme == .dark,
                       sign: light.sign?.offsetBy(dx: -frame.minX, dy: -frame.minY), touch: touch)
        }
    }
}

private struct LitSign: ViewModifier {
    @Environment(\.backdropLight) private var light
    /// Where the sign was last seen. When its page comes back from under a station or another tab it
    /// hasn't moved, so its place isn't reported again.
    @State private var place: CGRect?

    func body(content: Content) -> some View {
        if let light {
            content
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                    place = frame
                    light.sign = frame
                }
                .onAppear { light.sign = place }
                .onDisappear { light.sign = nil }
        } else {
            content
        }
    }
}
