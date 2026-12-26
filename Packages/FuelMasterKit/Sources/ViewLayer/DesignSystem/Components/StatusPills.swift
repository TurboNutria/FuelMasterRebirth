import DesignTokens
import SwiftUI

/// "Actualizando…" while new prices load over the cache. Never announced: it would be noise
/// every 30 minutes (canvas: Accesibilidad).
public struct UpdatingPill: View {
    @Environment(\.isInPanel) private var isInPanel

    public init() {}

    public var body: some View {
        if isInPanel {
            // Solid: the panel under it is glass already.
            pill.background(ColorTokens.surface, in: .capsule)
        } else {
            pill.glassEffect(.regular, in: .capsule)
        }
    }

    private var pill: some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text("Actualizando…", bundle: .module)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(ColorTokens.textSecondary)
        .padding(.horizontal, 14)
        .frame(minHeight: 36)
    }
}

/// Red "Sin conexión · precios de hace 2 h" with a close button. Announced once per set of cached
/// prices, not each time it appears: it reappeared, and spoke again, on every tab switch. The view
/// model remembers a dismissal until the connection comes back.
public struct OfflinePill: View {
    /// "hace 2 h", from `DisplayFormat.relativeTimeInSentence`. Nil when nothing is cached.
    let age: String?
    /// When the cached prices were published: a new date means new prices, so being offline
    /// again after them is worth saying again.
    let pricesDate: Date?
    let onDismiss: () -> Void

    public init(age: String?, pricesDate: Date? = nil, onDismiss: @escaping () -> Void) {
        self.age = age
        self.pricesDate = pricesDate
        self.onDismiss = onDismiss
    }

    /// The prices date last announced, shared by every pill (Mapa and Gasolineras each draw one).
    @MainActor private static var announcedPricesDate: Date??

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash")
                .accessibilityHidden(true)
            Text(message)
                .font(.subheadline.weight(.semibold))
            Button(action: onDismiss) {
                Label { Text("Cerrar aviso", bundle: .module) } icon: { Image(systemName: "xmark") }
                    .labelStyle(.iconOnly)
                    .font(.caption.weight(.heavy))
                    .frame(width: 26, height: 26)
                    .background(.white.opacity(0.22), in: .circle)
                    // A 44 pt tap area around the 26 pt circle...
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            // ...that reaches past the pill, which keeps its 36 pt height.
            .padding(-9)
        }
        .foregroundStyle(.white)
        .padding(.leading, 14)
        .padding(.trailing, 6)
        .frame(minHeight: 36)
        .background(ColorTokens.offline, in: .capsule)
        .shadow(color: ColorTokens.offline.opacity(0.35), radius: 8, y: 6)
        .accessibilityElement(children: .contain)
        .onAppear {
            guard Self.announcedPricesDate != .some(pricesDate) else { return }
            Self.announcedPricesDate = .some(pricesDate)
            AccessibilityNotification.Announcement(message).post()
        }
    }

    private var message: String {
        guard let age else { return String(localized: "Sin conexión", bundle: .module) }
        return String(localized: "Sin conexión · precios de \(age)", bundle: .module,
                      comment: "Offline pill; the argument reads like “hace 2 h”")
    }
}

#Preview("Pills") {
    VStack(spacing: 20) {
        UpdatingPill()
        OfflinePill(age: "hace 2 h") {}
    }
    .padding(40)
    .background(ColorTokens.background)
}
