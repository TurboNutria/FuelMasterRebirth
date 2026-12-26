import DesignTokens
import SwiftUI

extension View {
    /// The page's background, out to its edges. Shaded by the GPU: it's drawn once, then again only
    /// while the page scrolls, a touch moves it (see `movesBackdrop()`) or the look changes. A screen in
    /// a panel draws none, so the panel shows through, and only moves the light of the page behind it.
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
    @Environment(\.backdropLight) private var outer
    @State private var own = BackdropLight()

    @ViewBuilder func body(content: Content) -> some View {
        if isInPanel {
            moving(outer, content)
                #if os(iOS)
                // The stack's own, which is opaque.
                .containerBackground(.clear, for: .navigation)
                #endif
        } else {
            moving(own, content)
                .environment(\.backdropLight, own)
                .background {
                    ZStack {
                        ColorTokens.background
                        if isShaded { Backdrop(light: own) }
                    }
                    .ignoresSafeArea()
                }
        }
    }

    private func moving(_ light: BackdropLight?, _ content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, offset in
                let isStill = reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled
                light?.scroll = isStill ? 0 : offset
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

    func body(content: Content) -> some View {
        if let light {
            content
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { light.sign = $0 }
                .onDisappear { light.sign = nil }
        } else {
            content
        }
    }
}
