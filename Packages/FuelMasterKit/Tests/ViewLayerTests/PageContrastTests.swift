import DesignTokens
import DomainLayer
import SwiftUI
import Testing
@testable import ViewLayer
import ViewModelLayer

/// Xcode's own contrast audit fails falsely on shaded pages, so this is what holds them to 4.5:1:
/// every ink the app writes on a page, against the darkest and the lightest the page ever gets, bare
/// and through a plate.
@Suite("Contrast on the shaded page") @MainActor
struct PageContrastTests {
    @Test(arguments: [ColorScheme.light, .dark], [false, true])
    func everythingWrittenOnThePageReads(scheme: ColorScheme, onPlate: Bool) throws {
        let page = try PageProbe.shared.luminance(in: scheme, plate: onPlate ? ColorTokens.plate : nil)
        for (name, ink) in Ink.onPage {
            let light = ink.luminance(in: scheme)
            let ratio = min(contrast(light, page.lowerBound), contrast(light, page.upperBound))
            #expect(ratio >= 4.5, "\(name) \(ratio)")
        }
    }

    /// The panel beside the map is glass over it: the iPad's sidebar, or our own. Without its coat, this
    /// is the darkest that glass got by day and the lightest by night, on iPadOS 27.2: over the ocean seen
    /// from afar, and over the orange and the blue of the price heat map. By night the map alone is always
    /// milder, as is iPadOS 26.5.
    @Test(arguments: [ColorScheme.light, .dark], [false, true])
    func everythingWrittenOnTheSidePanelReads(scheme: ColorScheme, onPlate: Bool) throws {
        let isDark = scheme == .dark
        let glasses: [(PanelCoat, UInt32)] = isDark
            ? [(.sidebar, 0x5C4339), (.sidebar, 0x464955), (.ourGlass, 0x9B5948), (.ourGlass, 0x3469A3)]
            : [(.sidebar, 0x84E3FD), (.sidebar, 0xE2C3C1), (.sidebar, 0xB7C9E9),
               (.ourGlass, 0x94F3FF), (.ourGlass, 0xFFCFAF), (.ourGlass, 0xB8DBFF)]
        for (coat, glass) in glasses {
            let panel = try PageProbe.shared.luminance(in: scheme, plate: onPlate ? ColorTokens.plate : nil,
                                                       panel: (coat, Color(hex: glass)))
            for (name, ink) in Ink.onPage {
                let light = ink.luminance(in: scheme)
                let ratio = min(contrast(light, panel.lowerBound), contrast(light, panel.upperBound))
                #expect(ratio >= 4.5, "\(name) \(ratio) on \(String(glass, radix: 16))")
            }
        }
    }

    /// A cell lies on the page or on a plate: the search field in a panel, the calendar's chosen day.
    @Test(arguments: [ColorScheme.light, .dark], [false, true])
    func everythingWrittenOnACellReads(scheme: ColorScheme, onPlate: Bool) throws {
        let cell = ColorTokens.pageCell.over(onPlate ? ColorTokens.plate : .clear, in: scheme)
        let page = try PageProbe.shared.luminance(in: scheme, plate: cell)
        for ink in [ColorTokens.textPrimary, ColorTokens.pageCellSecondary] {
            let light = ink.luminance(in: scheme)
            #expect(min(contrast(light, page.lowerBound), contrast(light, page.upperBound)) >= 4.5)
        }
    }
}

/// The contrast ratio of two relative luminances.
func contrast(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }

// Colours are resolved on the main actor only: off it, with tests running side by side, SwiftUI
// deadlocks and the whole run hangs.
@MainActor extension Color {
    func resolved(in scheme: ColorScheme) -> Resolved {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        return resolve(in: environment)
    }

    /// This colour and the one under it, both see-through, as a single one.
    func over(_ under: Color, in scheme: ColorScheme) -> Color {
        let top = resolved(in: scheme), bottom = under.resolved(in: scheme)
        let alpha = top.opacity + bottom.opacity * (1 - top.opacity)
        func mix(_ part: KeyPath<Resolved, Float>) -> Double {
            Double((top[keyPath: part] * top.opacity + bottom[keyPath: part] * bottom.opacity * (1 - top.opacity)) / alpha)
        }
        return Color(.sRGB, red: mix(\.red), green: mix(\.green), blue: mix(\.blue), opacity: Double(alpha))
    }

    /// Relative luminance, as in the contrast formula.
    func luminance(in scheme: ColorScheme) -> Double {
        let color = resolved(in: scheme)
        return 0.2126 * Double(color.linearRed) + 0.7152 * Double(color.linearGreen) + 0.0722 * Double(color.linearBlue)
    }
}

@MainActor enum Ink {
    /// Everything the app writes with straight on a page.
    static var onPage: [(name: String, color: Color)] {
        var inks = [("primary", ColorTokens.textPrimary), ("secondary", ColorTokens.textSecondary),
                    ("closed", ColorTokens.closed), ("down", ColorTokens.priceDown), ("up", ColorTokens.priceUp)]
        inks += AccentPreset.allCases.map { ("\($0)", AccentColors.colors(for: .preset($0)).tint) }
        // A pale yellow, a navy, a mid grey and two pure colours, as someone could pick them.
        inks += [0xFFE066, 0x1A2A5A, 0x808080, 0x00FFFF, 0xFF0000].map { (hex: UInt32) in
            ("custom \(String(hex, radix: 16))", AccentColors.colors(for: .custom(CustomColor(hex: hex))).tint)
        }
        for scale in PriceScale.allCases {
            for level in [PriceLevel.cheap, .average, .expensive] {
                let pin = PriceLevelColors.pin(for: level, scale: scale)
                inks.append(("\(scale) \(level)", pin.rim == nil ? pin.background : pin.foreground))
            }
        }
        return inks
    }
}
