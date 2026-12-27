#if os(iOS)
import CarPlay
import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// The car's price pins: the map's neutral chip, and the filled chip when selected (Bear note 06,
/// "Pin and chip images"). Drawn at the car screen's scale, in light and dark so the map can switch
/// with day and night, and kept small enough for the template's pin sizes.
@MainActor
final class PinImages {
    private struct Key: Hashable {
        let amount: Decimal
        let level: PriceLevel
        let selected: Bool
        let scale: CGFloat
        let priceScale: PriceScale
        let limitWidth: CGFloat
        let limitHeight: CGFloat
    }

    private struct LogoKey: Hashable {
        let brand: Brand?
        let scale: CGFloat
    }

    private var cache: [Key: UIImage] = [:]
    private var logos: [LogoKey: UIImage] = [:]
    private let renderer = ImageRenderer(content: AnyView(EmptyView()))

    /// A chip no bigger than `limit`: the template's pin size, or a list row's image size.
    func image(for summary: StationSummary, selected: Bool, displayScale: CGFloat, priceScale: PriceScale,
               limit: CGSize) -> UIImage {
        let key = Key(amount: summary.price.amount, level: summary.level, selected: selected, scale: displayScale,
                      priceScale: priceScale, limitWidth: limit.width, limitHeight: limit.height)
        if let image = cache[key] { return image }
        let image = Self.dynamic(
            light: render(summary, selected: selected, scheme: .light, key: key, limit: limit),
            dark: render(summary, selected: selected, scheme: .dark, key: key, limit: limit)
        )
        // A new car or price scale makes the old images useless; a dozen pins never need more.
        if cache.count > 200 { cache.removeAll() }
        cache[key] = image
        return image
    }

    /// The brand's logo for a Favoritas row, or the generic one.
    func logo(for brand: Brand?, displayScale: CGFloat) -> UIImage {
        let key = LogoKey(brand: brand, scale: displayScale)
        if let image = logos[key] { return image }
        let size = min(CPListItem.maximumImageSize.width, CPListItem.maximumImageSize.height)
        let images = [ColorScheme.light, .dark].map { scheme in
            renderer.content = AnyView(StationLogo(brand: brand, size: size).environment(\.colorScheme, scheme))
            renderer.scale = displayScale
            return renderer.uiImage ?? UIImage()
        }
        let image = Self.dynamic(light: images[0], dark: images[1])
        logos[key] = image
        return image
    }

    /// One image that follows the car's day and night appearance.
    private static func dynamic(light: UIImage, dark: UIImage) -> UIImage {
        let asset = UIImageAsset()
        asset.register(light, with: UITraitCollection(userInterfaceStyle: .light))
        asset.register(dark, with: UITraitCollection(userInterfaceStyle: .dark))
        return asset.image(with: UITraitCollection(userInterfaceStyle: .dark))
    }

    private func render(_ summary: StationSummary, selected: Bool, scheme: ColorScheme, key: Key, limit: CGSize) -> UIImage {
        renderer.content = AnyView(
            PriceChip(amount: summary.price.amount, level: summary.level, size: .car,
                      style: selected ? .filled : .pin)
                // No margin: the chip is scaled down to the car's pin size, so every point of
                // margin shrinks the digits (too small to read in a real car, 2026-12-24).
                .padding(0.5)
                .environment(\.colorScheme, scheme)
                .environment(\.priceScale, key.priceScale)
        )
        renderer.scale = key.scale
        let image = renderer.uiImage ?? UIImage()
        return Self.fit(image, in: limit)
    }

    /// Scales the chip down, keeping its shape, when it's wider or taller than the car allows.
    private static func fit(_ image: UIImage, in limit: CGSize) -> UIImage {
        let size = image.size
        guard limit.width > 0, limit.height > 0, size.width > limit.width || size.height > limit.height else { return image }
        let ratio = min(limit.width / size.width, limit.height / size.height)
        let target = CGSize(width: (size.width * ratio).rounded(), height: (size.height * ratio).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
#endif
