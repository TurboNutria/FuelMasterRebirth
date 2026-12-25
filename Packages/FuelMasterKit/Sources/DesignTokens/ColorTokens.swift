import DomainLayer
import SwiftUI
import ViewModelLayer

/// Colour tokens from the design canvas (Fundamentos and Apariencia). Light / dark pairs.
/// Shared by the iPhone views (ViewLayer) and the watch views (WatchViewLayer).
/// "Monolito" (2026-12-10): a warm ground, like forecourt concrete in daylight, and a warm
/// graphite ramp in dark mode (background, then surface and cell a step lighter each, with
/// hairlines a little above the background).
public enum ColorTokens {
    public static let background = Color(light: 0xF6F4EF, dark: 0x1C1B19)
    public static let surface = Color(light: 0xFFFFFF, dark: 0x262421)
    public static let cell = Color(light: 0xEDE9E1, dark: 0x33312D)
    /// `cell` for controls that sit on the page. See-through, like the hairlines, so both follow a
    /// shaded page; on `background` they come out at the canvas colours, #EDE9E1 / #33312D here and
    /// #E4E0D7 / #35332F for the hairlines.
    public static let pageCell = Color(light: 0x9C8663, 0.10, dark: 0xE4DAC7, 0.115, highLight: 0xEDE9E1, highDark: 0x33312D)
    /// `textSecondary` on `pageCell`, which in dark mode is lighter than the page: a step brighter there.
    public static let pageCellSecondary = Color(light: 0x5F5B53, dark: 0xB8B4AB, highLight: 0x3E3B35, highDark: 0xD8D4CC)
    /// A see-through plate for rows that would float loose on a shaded page. In dark mode it's a grey,
    /// not a veil of white: that dims the page where it's brightest, so the text on it still reads.
    public static let plate = Color(light: 0xFFFFFF, 0.46, dark: 0x33312D, 0.45, highLight: 0xFFFFFF, highDark: 0x33312D)
    public static let plateRim = Color(light: 0xFFFFFF, 0.75, dark: 0xFFF8EB, 0.10, highLight: 0xC4BEB2, highDark: 0x5C5953)
    // Increase Contrast: hairlines, outlines and secondary text a step further from the background.
    public static let separator = Color(light: 0x604D27, 0.12, dark: 0xF5ECD8, 0.115, highLight: 0xC4BEB2, highDark: 0x5C5953)
    /// Outline of unselected filter chips.
    public static let chipBorder = Color(light: 0xCFC9BD, dark: 0x4D4A45, highLight: 0x8F897D, highDark: 0x7D7972)
    public static let textPrimary = Color(light: 0x1C1B19, dark: 0xF5F3EE, highLight: 0x000000, highDark: 0xFFFFFF)
    public static let textSecondary = Color(light: 0x5F5B53, dark: 0xA8A49B, highLight: 0x3E3B35, highDark: 0xD8D4CC)
    public static let closed = Color(light: 0x6E6A61, dark: 0xA8A49B, highLight: 0x3E3B35, highDark: 0xD8D4CC)
    public static let offline = Color(light: 0xC42B1C, dark: 0xC42B1C, highLight: 0x9E1F13, highDark: 0x9E1F13)
    /// "↓ 0,020 €" / "↑ 0,010 €" in Favoritos (canvas colours, lighter in dark mode).
    public static let priceDown = Color(light: 0x1E5E2C, dark: 0x5BD07A, highLight: 0x14461F, highDark: 0x8BE5A3)
    public static let priceUp = Color(light: 0xA3261B, dark: 0xFF7B70, highLight: 0x7F1D14, highDark: 0xFFA9A1)
    /// Map pins and group circles: white on the light map, a graphite a step above the dark one.
    public static let pinSurface = Color(light: 0xFFFFFF, dark: 0x3B3935)

    // The price sign: a dark panel in both modes (in dark mode darker than the page, which its own
    // light brightens) with lit digits, as on the forecourt totem. Everything on it uses only these
    // colours (see `isOnSign`), never the accent, which is too dark there in light mode.
    public static let sign = Color(light: 0x1F1E1D, dark: 0x121110)
    public static let signText = Color(hex: 0xF4F2EC)
    /// Secondary text on the sign: 6:1 on it.
    public static let signSecondary = Color(hex: 0xADA99F)
    /// The selected row on the sign.
    public static let signRow = Color(light: 0x2F2D2A, dark: 0x3A3834)
    /// Lit digits: every price.
    public static let signAmber = Color(hex: 0xFFB547)
    /// Below the average or down since yesterday, and the other way round.
    public static let signGreen = Color(hex: 0x9DF945)
    public static let signRed = Color(hex: 0xFF7B70)
    public static let signSeparator = Color(light: 0xFFF5E1, 0.16, dark: 0xFFF5E1, 0.16, highLight: 0x5C5953, highDark: 0x5C5953)
}

/// Accent presets: fill, label on the fill, and the tint used for text and icons on light surfaces.
public struct AccentColors: Sendable {
    public let fill: Color
    public let onFill: Color
    public let tint: Color

    public static func colors(for choice: AccentChoice) -> AccentColors {
        switch choice {
        // Tints are for text and icons: lighter in dark mode so they stay readable on graphite, and
        // darker with Increase Contrast (canvas: orange text becomes #8A3D00).
        case .preset(.orange): AccentColors(fill: Color(light: 0xF28C28, dark: 0xF59E45), onFill: Color(hex: 0x2B1300),
                                             tint: Color(light: 0xA84B00, dark: 0xF59E45, highLight: 0x8A3D00, highDark: 0xFFBE7A))
        case .preset(.blue): AccentColors(fill: Color(hex: 0x0B63C4), onFill: .white,
                                           tint: Color(light: 0x0B63C4, dark: 0x5AA2F0, highLight: 0x084D99, highDark: 0x8EC1F7))
        case .preset(.green): AccentColors(fill: Color(hex: 0x1E7B34), onFill: .white,
                                            tint: Color(light: 0x1E7B34, dark: 0x4CC36B, highLight: 0x166028, highDark: 0x84DC9C))
        case .preset(.purple): AccentColors(fill: Color(hex: 0x7C3AED), onFill: .white,
                                             tint: Color(light: 0x7C3AED, dark: 0xA78BFA, highLight: 0x6425C9, highDark: 0xC9B8FC))
        case .preset(.pink): AccentColors(fill: Color(hex: 0xD6336C), onFill: .white,
                                           tint: Color(light: 0xB8285A, dark: 0xF472A6, highLight: 0x9A1F4A, highDark: 0xF9A8C9))
        case .preset(.graphite): AccentColors(fill: Color(hex: 0x4B5563), onFill: .white,
                                               tint: Color(light: 0x4B5563, dark: 0xA1A1AA, highLight: 0x374151, highDark: 0xD4D4D8))
        case .custom(let rgb):
            AccentColors(fill: Color(rgb), onFill: rgb.prefersDarkLabel ? Color(hex: 0x1C1C1E) : .white, tint: customTint(rgb))
        }
    }

    /// The picked colour as text: darkened on light pages and lightened on dark ones until it
    /// reads at 4.5:1 (7:1 with Increase Contrast). A pale yellow or a navy otherwise left the
    /// menus, links and checkmarks nearly invisible. Measured against the darkest a light page gets
    /// and the lightest a dark one does (the limits `Backdrop.metal` keeps to), so it also holds on
    /// the flat colours.
    private static func customTint(_ rgb: CustomColor) -> Color {
        let light = CustomColor(hex: 0xECECEC)
        let dark = CustomColor(hex: 0x343434)
        return Color(light: rgb.readable(on: light).hex, dark: rgb.readable(on: dark).hex,
                     highLight: rgb.readable(on: light, ratio: 7).hex, highDark: rgb.readable(on: dark, ratio: 7).hex)
    }
}

/// Chip colours per price level and scale: background and text. No outlines, so every fill
/// must stand apart from the page background on its own.
public struct PriceLevelColors: Sendable {
    public let background: Color
    public let foreground: Color
    /// A hairline around neutral pins, which keeps overlapping ones apart.
    public var rim: Color? = nil

    public static func colors(for level: PriceLevel, scale: PriceScale) -> PriceLevelColors {
        switch (scale, level) {
        case (.trafficLight, .cheap):
            PriceLevelColors(background: Color(light: 0x1E7B34, dark: 0x4CC36B), foreground: Color(light: 0xFFFFFF, dark: 0x062B12))
        case (.trafficLight, .average):
            PriceLevelColors(background: Color(hex: 0xFFEAA0), foreground: Color(hex: 0x5C4400))
        case (.trafficLight, .expensive):
            PriceLevelColors(background: Color(hex: 0xEF5350), foreground: Color(hex: 0x2B0000))
        case (.blueOrange, .cheap):
            PriceLevelColors(background: Color(hex: 0x0B63C4), foreground: .white)
        case (.blueOrange, .average):
            PriceLevelColors(background: Color(light: 0xE4E6EB, dark: 0x3A3A40), foreground: Color(light: 0x1C1C1E, dark: 0xF2F2F7))
        case (.blueOrange, .expensive):
            PriceLevelColors(background: Color(hex: 0xFFD6B3), foreground: Color(hex: 0x8A3300))
        case (.monochrome, .cheap):
            // Inverted in dark mode, or the darkest chip would vanish on a dark background.
            PriceLevelColors(background: Color(light: 0x1C1C1E, dark: 0xF2F2F7), foreground: Color(light: 0xFFFFFF, dark: 0x1C1C1E))
        // Average is always the chip closest to the page, expensive a step further, cheap the strongest.
        case (.monochrome, .average):
            PriceLevelColors(background: Color(light: 0xE4E6EB, dark: 0x3A3A40), foreground: Color(light: 0x1C1C1E, dark: 0xF2F2F7))
        case (.monochrome, .expensive):
            PriceLevelColors(background: Color(light: 0x9CA3AF, dark: 0x6E6E76), foreground: Color(light: 0x1C1C1E, dark: 0xF2F2F7))
        }
    }
}

extension PriceLevelColors {
    /// Map pins: a neutral chip with the level in the digits, so a street of dear stations doesn't
    /// turn the map into one block of colour. Each ink reads at 4.5:1 on `pinSurface` (7:1 with
    /// Increase Contrast). Average stays neutral; monochrome has no hue to give, so its cheap pin
    /// keeps the dark fill and expensive drops to grey. A nil level is the "---" placeholder.
    public static func pin(for level: PriceLevel?, scale: PriceScale) -> PriceLevelColors {
        func onSurface(_ foreground: Color) -> PriceLevelColors {
            PriceLevelColors(background: ColorTokens.pinSurface, foreground: foreground, rim: ColorTokens.chipBorder)
        }
        func ink(_ light: UInt32, _ dark: UInt32, _ highLight: UInt32, _ highDark: UInt32) -> PriceLevelColors {
            onSurface(Color(light: light, dark: dark, highLight: highLight, highDark: highDark))
        }
        guard let level else { return onSurface(ColorTokens.textSecondary) }
        switch (scale, level) {
        case (_, .average): return onSurface(ColorTokens.textPrimary)
        case (.trafficLight, .cheap): return ink(0x1E7B34, 0x6FDC8C, 0x14461F, 0x9BEBB0)
        case (.trafficLight, .expensive): return ink(0xB3261E, 0xFF8A80, 0x8E1C16, 0xFFB4AC)
        case (.blueOrange, .cheap): return ink(0x0B63C4, 0x6CB4FF, 0x084D99, 0x9CCBFF)
        case (.blueOrange, .expensive): return ink(0xB04A00, 0xFFB27A, 0x8A3D00, 0xFFCBA0)
        case (.monochrome, .cheap): return colors(for: .cheap, scale: .monochrome)
        case (.monochrome, .expensive): return onSurface(ColorTokens.textSecondary)
        }
    }
}

extension Color {
    public init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: 1)
    }

    init(light: UInt32, dark: UInt32) {
        self.init(light: light, dark: dark, highLight: light, highDark: dark)
    }

    /// Light / dark pairs, with their Increase Contrast versions.
    init(light: UInt32, dark: UInt32, highLight: UInt32, highDark: UInt32) {
        self.init(light: light, 1, dark: dark, 1, highLight: highLight, highDark: highDark)
    }

    /// The same with an opacity after the light and the dark one; Increase Contrast is always solid.
    init(light: UInt32, _ lightOpacity: Double, dark: UInt32, _ darkOpacity: Double, highLight: UInt32, highDark: UInt32) {
        #if os(watchOS)
        // The watch is always dark and has no trait-based colours.
        self = Color(hex: dark).opacity(darkOpacity)
        #elseif canImport(UIKit)
        self.init(uiColor: UIColor { traits in
            let isDark = traits.userInterfaceStyle == .dark
            let isHigh = traits.accessibilityContrast == .high
            let hex = isHigh ? (isDark ? highDark : highLight) : (isDark ? dark : light)
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: isHigh ? 1 : isDark ? darkOpacity : lightOpacity)
        })
        #else
        // macOS only runs the package's tests, which measure both sides.
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: isDark ? darkOpacity : lightOpacity)
        })
        #endif
    }

    public init(_ rgb: CustomColor) {
        self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
    }
}

extension CustomColor {
    /// Relative luminance check: light custom colours get a dark label so it stays readable.
    var prefersDarkLabel: Bool {
        // Contrast against white (1.05 / (L + 0.05)) drops below 4.5:1 above ≈ 0.183.
        relativeLuminance > 0.183
    }
}
