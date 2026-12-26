import DomainLayer
import SwiftUI
#if os(iOS)
import WidgetKit
#endif

/// A chain's bundled white badge, sized consistently across maps, lists, and widgets.
public struct BrandLogo: View {
    let brand: Brand
    let size: CGFloat
    let rendersInTintedWidget: Bool

    public init(brand: Brand, size: CGFloat, rendersInTintedWidget: Bool = false) {
        self.brand = brand
        self.size = size
        self.rendersInTintedWidget = rendersInTintedWidget
    }

    public var body: some View {
        artwork
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    @ViewBuilder private var artwork: some View {
        let image = Image(brand: brand).resizable().interpolation(.high)
        #if os(iOS)
        if rendersInTintedWidget {
            image.widgetAccentedRenderingMode(.desaturated)
        } else {
            image
        }
        #else
        image
        #endif
    }
}

/// A row's logo: the chain's, or a plain pump on a grey disc for signs the app has no logo for,
/// so names stay lined up down the list.
public struct StationLogo: View {
    let brand: Brand?
    let size: CGFloat

    @Environment(\.isOnSign) private var isOnSign

    public init(brand: Brand?, size: CGFloat) {
        self.brand = brand
        self.size = size
    }

    public var body: some View {
        if let brand {
            BrandLogo(brand: brand, size: size)
        } else {
            Image(systemName: "fuelpump.fill")
                .font(.system(size: size * 0.42))
                .foregroundStyle(isOnSign ? ColorTokens.signSecondary : ColorTokens.textSecondary)
                .frame(width: size, height: size)
                .background(isOnSign ? ColorTokens.signRow : ColorTokens.cell, in: .circle)
                .accessibilityHidden(true)
        }
    }
}

extension Image {
    /// The chain's logo from this target's asset catalogue. Other targets must use this rather
    /// than `Image(_:bundle: .module)`, which would look in their own bundle.
    public init(brand: Brand) {
        self.init("brand-\(brand.rawValue)", bundle: .module)
    }
}

#Preview("Brand logos") {
    LazyVGrid(columns: Array(repeating: GridItem(.fixed(44)), count: 6)) {
        ForEach(Brand.allCases, id: \.self) { BrandLogo(brand: $0, size: 40) }
    }
    .padding()
    .background(.gray)
}
