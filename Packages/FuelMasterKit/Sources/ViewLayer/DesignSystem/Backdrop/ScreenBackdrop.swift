import DesignTokens
import SwiftUI
import ViewModelLayer

extension View {
    /// The page's background, out to its edges. Shaded by the GPU: it's drawn once, then again only
    /// while the page scrolls, a touch moves it (see `movesBackdrop()`) or the look changes. Inside a
    /// page that already has one (a screen in the side panel) it draws its own piece of that page and
    /// moves the same light.
    ///
    /// Flat with Reduce Transparency or Increase Contrast; still with Reduce Motion or in Low Power Mode.
    func screenBackdrop() -> some View { modifier(ScreenBackdrop()) }

    /// A lit forecourt sign: the page's backdrop catches its light.
    func litSign() -> some View { modifier(LitSign()) }
}

private struct ScreenBackdrop: ViewModifier {
    @AppStorage(BackdropStyle.key) private var style = BackdropStyle.bodywork
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.backdropLight) private var outer
    @State private var own = BackdropLight()

    func body(content: Content) -> some View {
        let light = outer ?? own
        content
            .environment(\.backdropLight, light)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, offset in
                let isStill = reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled
                light.scroll = isStill ? 0 : offset
            }
            .background {
                ZStack {
                    ColorTokens.background
                    if style != .flat, !reduceTransparency, contrast != .increased {
                        Backdrop(style: style, light: light, isPage: outer == nil)
                    }
                }
                .ignoresSafeArea()
            }
    }
}

/// The shaded page itself. The only view that reads the light, so the only one that scrolling updates.
private struct Backdrop: View {
    let style: BackdropStyle
    let light: BackdropLight
    /// Whether this is the page itself, rather than a screen inside it.
    let isPage: Bool

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.backdropTouch) private var touch
    @Environment(StationListViewModel.self) private var stationList: StationListViewModel?

    var body: some View {
        let land = land
        TimelineView(.animation(paused: !(touch?.isMoving ?? false))) { timeline in
            let pose = touch?.motion.pose(at: timeline.date.timeIntervalSinceReferenceDate) ?? TouchMotion.Pose()
            GeometryReader { proxy in
                let frame = proxy.frame(in: .global)
                let page = isPage ? frame : light.page ?? frame
                if let shader = style.shader(page: page.offsetBy(dx: -frame.minX, dy: -frame.minY),
                                             scroll: light.scroll, isDark: colorScheme == .dark,
                                             sign: light.sign?.offsetBy(dx: -frame.minX, dy: -frame.minY),
                                             touch: pose.offsetBy(dx: -frame.minX, dy: -frame.minY), land: land) {
                    Rectangle().fill(shader)
                }
            }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
            if isPage { light.page = frame }
        }
    }

    private var land: [Float] {
        guard style == .relief, let rows = stationList?.state.content?.rows else { return BackdropLand.sample }
        return BackdropLand.land(from: rows)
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
