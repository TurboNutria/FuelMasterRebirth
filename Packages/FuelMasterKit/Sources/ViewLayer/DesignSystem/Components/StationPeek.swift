import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer
#if os(iOS)
import UIKit
#endif

/// What Compartir sends with the Apple Maps link, from the detail and from a row's menu:
/// «Ballenoil · Diésel 1,859 € · Ronda de Segovia, 37, 28005 Madrid».
enum StationShare {
    static func message(_ station: Station, price: Price?, format: DisplayFormat) -> String {
        let address = station.address
        var parts = [station.name]
        if let price {
            parts.append("\(String(localized: price.product.displayName)) \(format.priceWithCurrency(price.amount))")
        }
        parts.append("\(address.street), \(address.postcode) \(address.locality)")
        return parts.joined(separator: " · ")
    }
}

/// The peek of a station held down: its page in small, with the header on the shaded page and the
/// price on a sign, from what the row already has.
struct StationPeek: View {
    let summary: StationSummary
    let hours: HoursSummary

    @Environment(\.displayFormat) private var format

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 12) {
                    if let brand = summary.station.brand {
                        BrandLogo(brand: brand, size: 36)
                    }
                    Text(summary.station.name)
                        .font(.system(.title2, weight: .bold).width(.condensed))
                        .foregroundStyle(ColorTokens.textPrimary)
                }
                .padding(.bottom, 4)
                Text(addressLine)
                    .foregroundStyle(ColorTokens.textSecondary)
                HStack(spacing: 0) {
                    HoursLabel(hours)
                    if let distance = summary.distance {
                        Text(verbatim: " · \(format.distance(meters: distance))").monospacedDigit()
                    }
                }
                .foregroundStyle(ColorTokens.textSecondary)
            }
            .font(.subheadline)
            VStack(alignment: .leading, spacing: 8) {
                FuelTag(product: summary.price.product)
                SignPrice(summary.price, level: summary.level, size: 64) {}
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: StationSpeech.price(summary.price, level: summary.level, belowAverage: nil,
                                                                   format: format)))
            .signPadding()
            .signPanel()
            .padding(.horizontal, Metrics.signMargin - Metrics.screenMargin)
        }
        .padding(.horizontal, Metrics.screenMargin)
        .padding(.top, 20)
        .padding(.bottom, Metrics.signMargin)
        .frame(maxWidth: .infinity, alignment: .leading)
        // As tall as it was measured: a hair less room, from rounding, cut a two-line address to one.
        .fixedSize(horizontal: false, vertical: true)
        .screenBackdrop()
    }

    private var addressLine: String {
        let address = summary.station.address
        return "\(address.street) · \(address.postcode) \(address.locality)"
    }
}

/// What rises under the finger when a station is held: how much room it takes at the sides, its
/// corners, and the colour it stands on.
struct Lift {
    let sideRoom: CGFloat
    let cornerRadius: CGFloat
    let color: Color

    static let row = Lift(sideRoom: 12, cornerRadius: 16, color: ColorTokens.background)
    /// A whole sign, corners and all.
    static let sign = Lift(sideRoom: 0, cornerRadius: Metrics.signCorners, color: ColorTokens.sign)
    /// One of the stations on a sign that several share.
    static let onSign = Lift(sideRoom: 12, cornerRadius: 16, color: ColorTokens.sign)
}

extension View {
    /// Holding a row shows its peek with Añadir a / Quitar de favoritos and Compartir; tapping the
    /// peek opens the detail ("pop"). Apply it after the row's other modifiers but before List row
    /// modifiers: on iOS the row moves into a UIKit view that carries the menu. On a sign it goes on
    /// the padded content, before `signPanel()`: pressing then dims what's written and not the panel.
    func stationContextMenu(_ summary: StationSummary, hours: HoursSummary, isFavorite: Bool, lift: Lift = .row,
                            onToggleFavorite: @escaping () -> Void, onOpen: @escaping () -> Void) -> some View {
        modifier(StationContextMenu(summary: summary, hours: hours, isFavorite: isFavorite, lift: lift,
                                    onToggleFavorite: onToggleFavorite, onOpen: onOpen))
    }
}

private struct StationContextMenu: ViewModifier {
    let summary: StationSummary
    let hours: HoursSummary
    let isFavorite: Bool
    let lift: Lift
    let onToggleFavorite: () -> Void
    let onOpen: () -> Void

    @Environment(\.self) private var environment
    /// A finger is on the row.
    @State private var isPressed = false

    func body(content: Content) -> some View {
        #if os(iOS)
        // SwiftUI's own context menu has no way to act on a tap on its preview, so the menu is
        // UIKit's, on a clear view over the row (behind it, the row's button took the long press
        // as a tap); the row itself stays SwiftUI and keeps its VoiceOver element. The peek gets
        // this environment (format, accent, price scale), but it's a page of its own: with the row's
        // light it would draw a piece of the page behind it.
        content
            .opacity(isPressed ? 0.5 : 1)
            .overlay {
                PeekAndPop(preview: AnyView(StationPeek(summary: summary, hours: hours)
                                                .environment(\.backdropLight, nil)
                                                .environment(\.backdropTouch, nil)
                                                .environment(\.isOnSign, false)
                                                .environment(\.isInPanel, false)
                                                .environment(\.self, environment)),
                           actions: actions, lift: lift, isPressed: $isPressed)
            }
        #else
        content.contextMenu {
            Button(action: onToggleFavorite) { favoriteLabel }
            if let url = summary.station.shareURL {
                ShareLink(item: url, message: Text(shareMessage)) {
                    Label { Text("Compartir", bundle: .module) } icon: { Image(systemName: "square.and.arrow.up") }
                }
            }
        } preview: {
            StationPeek(summary: summary, hours: hours)
        }
        #endif
    }

    private var shareMessage: String {
        StationShare.message(summary.station, price: summary.price, format: environment.displayFormat)
    }

    private var favoriteLabel: some View {
        Label {
            isFavorite ? Text("Quitar de favoritos", bundle: .module) : Text("Añadir a favoritos", bundle: .module)
        } icon: {
            Image(systemName: isFavorite ? "star.slash" : "star")
        }
    }

    #if os(iOS)
    private var actions: PeekAndPopActions {
        PeekAndPopActions(
            favoriteTitle: isFavorite ? String(localized: "Quitar de favoritos", bundle: .module)
                : String(localized: "Añadir a favoritos", bundle: .module),
            favoriteImage: isFavorite ? "star.slash" : "star",
            shareItems: [shareMessage as Any] + (summary.station.shareURL.map { [$0 as Any] } ?? []),
            onToggleFavorite: onToggleFavorite,
            onOpen: onOpen
        )
    }
    #endif
}

#if os(iOS)
/// The clear view over a row takes its touches, so the row's button never shows its pressed
/// state. This view says when a finger is on it, and the row dims as the plain button style would.
/// Only the row: the page behind lights up under the finger, and a veil over both hid that. The
/// scroll view delays the touch a moment and cancels it once the list scrolls, so rows don't flash
/// while scrolling past.
private final class PressTrackingView: UIView {
    var onPress: ((Bool) -> Void)?

    private(set) var isPressed = false {
        didSet {
            if isPressed != oldValue { onPress?(isPressed) }
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        isPressed = true
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        isPressed = false
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event)
        isPressed = false
    }

    /// Stops showing the row as pressed, at once, though the finger is still on it.
    func letGo() {
        UIView.performWithoutAnimation { isPressed = false }
    }
}

struct PeekAndPopActions {
    let favoriteTitle: String
    let favoriteImage: String
    let shareItems: [Any]
    let onToggleFavorite: () -> Void
    let onOpen: () -> Void
}

/// The peek at the size it was measured, made smaller if the system gives it less room: with large text
/// it's taller than a peek may be, and only the middle of it showed.
private struct ShrinkingPeek: View {
    let peek: AnyView
    let size: CGSize

    var body: some View {
        GeometryReader { proxy in
            peek
                .frame(width: size.width, height: size.height)
                .scaleEffect(min(1, proxy.size.width / size.width), anchor: .topLeading)
        }
    }
}

/// A clear view over the row with a context menu interaction: the peek controller, the menu, and
/// the commit (tapping the peek) that opens the detail. A tap opens it too, since the row's button
/// below no longer gets touches. The lift is a snapshot of the row as drawn on screen.
private struct PeekAndPop: UIViewRepresentable {
    let preview: AnyView
    let actions: PeekAndPopActions
    let lift: Lift
    @Binding var isPressed: Bool

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIView(context: Context) -> UIView {
        let view = PressTrackingView()
        view.onPress = { [coordinator = context.coordinator] in coordinator.press($0) }
        view.isAccessibilityElement = false
        view.accessibilityElementsHidden = true
        view.addInteraction(UIContextMenuInteraction(delegate: context.coordinator))
        // The pointer's highlight on iPad, which the row's button gave before this view covered it.
        view.addInteraction(UIPointerInteraction(delegate: nil))
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped))
        // Let the touch end normally, so the pressed look clears on lift rather than on cancel.
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.parent = self
    }

    @MainActor final class Coordinator: NSObject, UIContextMenuInteractionDelegate {
        var parent: PeekAndPop

        init(parent: PeekAndPop) {
            self.parent = parent
        }

        @objc func tapped() { parent.actions.onOpen() }

        func press(_ isPressed: Bool) {
            // Dims at once; comes back gently, unless the lift is waiting to take its picture.
            let isGentle = !isPressed && UIView.areAnimationsEnabled
            withAnimation(isGentle ? .easeOut(duration: 0.2) : nil) { parent.isPressed = isPressed }
        }

        func contextMenuInteraction(_ interaction: UIContextMenuInteraction,
                                    configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? {
            let width = Self.peekWidth(in: interaction.view)
            return UIContextMenuConfiguration(identifier: nil) { [parent] in
                let height = UIHostingController(rootView: parent.preview)
                    .sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).height
                let size = CGSize(width: width, height: height)
                let controller = UIHostingController(rootView: ShrinkingPeek(peek: parent.preview, size: size))
                controller.preferredContentSize = size
                return controller
            } actionProvider: { [weak self] _ in
                self?.menu(from: interaction.view)
            }
        }

        /// An iPhone held upright gives a peek its whole width, less the margins. Anywhere else 343 pt is
        /// the most a peek gets, whatever the window (measured on iOS 26.5 and 27.2).
        private static func peekWidth(in view: UIView?) -> CGFloat {
            guard let view, let window = view.window else { return 343 }
            let traits = view.traitCollection
            let isUprightPhone = traits.userInterfaceIdiom == .phone && traits.horizontalSizeClass == .compact
                && traits.verticalSizeClass == .regular
            return isUprightPhone ? window.bounds.width - 32 : 343
        }

        func contextMenuInteraction(_ interaction: UIContextMenuInteraction,
                                    willPerformPreviewActionForMenuWith configuration: UIContextMenuConfiguration,
                                    animator: any UIContextMenuInteractionCommitAnimating) {
            let onOpen = parent.actions.onOpen
            animator.addCompletion { onOpen() }
        }

        func contextMenuInteraction(_ interaction: UIContextMenuInteraction,
                                    configuration: UIContextMenuConfiguration,
                                    highlightPreviewForItemWithIdentifier identifier: any NSCopying) -> UITargetedPreview? {
            interaction.view.flatMap(snapshotPreview)
        }

        /// The menu settles back onto a new picture: in the one that rose, the page was lit by the finger.
        func contextMenuInteraction(_ interaction: UIContextMenuInteraction,
                                    configuration: UIContextMenuConfiguration,
                                    dismissalPreviewForItemWithIdentifier identifier: any NSCopying) -> UITargetedPreview? {
            interaction.view.flatMap(snapshotPreview)
        }

        /// The row as drawn, with the room, corners and colour of its lift.
        private func snapshotPreview(of view: UIView) -> UITargetedPreview? {
            guard let window = view.window else { return nil }
            // What's behind the menu, which is in the window too by the time the row settles back.
            var screen = view
            while let parent = screen.superview, parent !== window { screen = parent }
            // The finger is still down, so undim the row first and let the snapshot wait for that.
            let tracking = view as? PressTrackingView, wasPressed = tracking?.isPressed ?? false
            tracking?.letGo()
            let lift = parent.lift
            let frame = view.convert(view.bounds, to: screen).insetBy(dx: -lift.sideRoom, dy: 0)
            guard let snapshot = screen.resizableSnapshotView(from: frame, afterScreenUpdates: wasPressed,
                                                              withCapInsets: .zero) else { return nil }
            let parameters = UIPreviewParameters()
            parameters.backgroundColor = UIColor(lift.color)
            parameters.visiblePath = UIBezierPath(roundedRect: CGRect(origin: .zero, size: frame.size),
                                                  cornerRadius: lift.cornerRadius)
            let target = UIPreviewTarget(container: view, center: CGPoint(x: view.bounds.midX, y: view.bounds.midY))
            return UITargetedPreview(view: snapshot, parameters: parameters, target: target)
        }

        private func menu(from view: UIView?) -> UIMenu {
            let actions = parent.actions
            let favorite = UIAction(title: actions.favoriteTitle, image: UIImage(systemName: actions.favoriteImage)) { _ in
                actions.onToggleFavorite()
            }
            let share = UIAction(title: String(localized: "Compartir", bundle: .module),
                                 image: UIImage(systemName: "square.and.arrow.up")) { [weak view] _ in
                guard let view else { return }
                Self.share(actions.shareItems, from: view)
            }
            return UIMenu(children: [favorite, share])
        }

        private static func share(_ items: [Any], from view: UIView) {
            guard var presenter = view.window?.rootViewController else { return }
            while let presented = presenter.presentedViewController { presenter = presented }
            let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
            controller.popoverPresentationController?.sourceView = view
            controller.popoverPresentationController?.sourceRect = view.bounds
            presenter.present(controller, animated: true)
        }
    }
}
#endif
