import DesignTokens
import SwiftUI
import ViewModelLayer

extension AppRouter {
    /// Whether a list's title and controls stay on screen while its rows pass under them. An iPhone held
    /// sideways and the accessibility text sizes don't have the room: there they scroll away.
    func keepsTopBar(at size: DynamicTypeSize) -> Bool {
        layoutMode != .sideBySide && !size.isAccessibilitySize
    }
}

extension View {
    /// `screenBackdrop()` for a scroll view or a list whose title and controls stay at the top. What
    /// scrolls fades out under them, so they always read against the page.
    ///
    /// Not `safeAreaBar`: on iOS 26.0 its glass turned nearly black with a sign under it.
    /// - Parameter barIsGlass: Lets rows show through the lower half of the bar. Without glass, over
    ///   plain text, they're gone by its lower edge.
    func screenBackdrop(barIsGlass: Bool, @ViewBuilder topBar: () -> some View) -> some View {
        // From the inside out: the mask takes the rows and not the page, and its safe area includes the bar.
        contentMargins(.top, UnderBar.fade, for: .scrollContent)
            .mask { UnderBar(clearTo: barIsGlass ? 0.5 : 0) }
            .screenBackdrop()
            .safeAreaInset(edge: .top, spacing: 0) {
                topBar()
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity)
                    // Taps between its controls would open the row that has faded out there.
                    .contentShape(.rect)
                    .onTapGesture {}
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("topBar")
                    .accessibilitySortPriority(1)
            }
    }

    /// The same fade for a page whose title scrolls away or sits in the system's bar: what scrolls is gone
    /// by the status bar, that bar or the panel's tab switcher. The system lets large text through behind
    /// the title or, on iOS 27, cuts the rows off with a bar in a colour of its own; under the switcher
    /// nothing faded them. The page leaves `UnderBar.fade` free at its top.
    func fadesAtTop() -> some View {
        mask { UnderBar(clearTo: 0) }
            .scrollEdgeEffectHidden(true, for: .top)
    }

    /// Fades out the end of a sign that reaches the glass floating at the bottom, as it does at the largest
    /// text sizes: over its black and its digits, neither the chosen tab's icon nor "Cómo llegar" stood out.
    /// Once the sign has scrolled clear, the rest passes under that glass as at any other size.
    /// - Parameter fades: Never changes on a page, or the page would start over.
    @ViewBuilder func signFadesAtBottom(_ fades: Bool = true) -> some View {
        if fades {
            mask { AboveBottomGlass() }
        } else {
            self
        }
    }

    /// The glass of a control in the bar. In a panel there's none: the panel is the glass.
    func barGlass() -> some View { modifier(BarGlass()) }

    /// An icon in the bar, 46 × 48 pt to tap: in ink on the bar's glass, in the accent in a panel.
    func barIcon() -> some View { modifier(BarIcon()) }
}

/// Fades out what scrolls under the bar: gone by `clearTo` of the way up its last 60 pt, whole again a
/// little below it.
private struct UnderBar: View {
    let clearTo: Double

    /// How far below the bar the fade starts. The content leaves this much room, so nothing is faded at rest.
    static let fade: CGFloat = 12
    private static let bar: CGFloat = 60

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                Color.clear.frame(height: max(0, proxy.safeAreaInsets.top - Self.bar * clearTo))
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                    .frame(height: Self.bar * clearTo + Self.fade)
                Color.black
            }
            .ignoresSafeArea()
        }
    }
}

/// Clear from the tab bar or the buttons at the bottom down, while the page's sign is there.
private struct AboveBottomGlass: View {
    @Environment(\.backdropLight) private var light

    private static let fade: CGFloat = 24

    var body: some View {
        GeometryReader { proxy in
            let reach = (light?.sign?.maxY ?? 0) - proxy.frame(in: .global).maxY + Self.fade
            let rest = Color.black.opacity(1 - min(max(reach / Self.fade, 0), 1))
            VStack(spacing: 0) {
                Color.black
                LinearGradient(colors: [.black, rest], startPoint: .top, endPoint: .bottom)
                    .frame(height: Self.fade)
                rest.frame(height: proxy.safeAreaInsets.bottom)
            }
            .ignoresSafeArea()
        }
    }
}

/// A word in the bar, such as "Editar": in ink on its own glass, in the accent in a panel.
struct BarButtonStyle: ButtonStyle {
    @Environment(\.isInPanel) private var isInPanel
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accentColors) private var accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(isInPanel ? accent.tint : ColorTokens.textPrimary)
            .opacity(!isEnabled ? 0.35 : configuration.isPressed ? 0.5 : 1)
            .padding(.horizontal, isInPanel ? 4 : 18)
            .frame(minHeight: 48)
            .contentShape(.rect)
            .barGlass()
    }
}

private struct BarIcon: ViewModifier {
    @Environment(\.isInPanel) private var isInPanel
    @Environment(\.accentColors) private var accent

    func body(content: Content) -> some View {
        content
            .foregroundStyle(isInPanel ? accent.tint : ColorTokens.textPrimary)
            .frame(minWidth: 46, minHeight: 48)
            .contentShape(.rect)
    }
}

private struct BarGlass: ViewModifier {
    @Environment(\.isInPanel) private var isInPanel

    func body(content: Content) -> some View {
        if isInPanel {
            content
        } else {
            content.glassEffect(.regular.interactive(), in: .capsule)
        }
    }
}
