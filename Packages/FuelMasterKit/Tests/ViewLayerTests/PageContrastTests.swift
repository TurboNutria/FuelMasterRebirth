import DesignTokens
import DomainLayer
import SwiftUI
import Testing
@testable import ViewLayer
import ViewModelLayer

/// Xcode's own contrast audit fails falsely on shaded pages, so this is what holds them to 4.5:1:
/// every ink the app writes on a page, against the darkest and the lightest the page ever gets.
@Suite("Contrast on the shaded page") @MainActor
struct PageContrastTests {
    @Test(arguments: [ColorScheme.light, .dark])
    func everythingWrittenOnThePageReads(scheme: ColorScheme) throws {
        let page = try PageProbe.shared.luminance(in: scheme, plate: nil)
        for (name, ink) in Ink.onPage {
            let light = ink.luminance(in: scheme)
            let ratio = min(contrast(light, page.lowerBound), contrast(light, page.upperBound))
            #expect(ratio >= 4.5, "\(name) \(ratio)")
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
