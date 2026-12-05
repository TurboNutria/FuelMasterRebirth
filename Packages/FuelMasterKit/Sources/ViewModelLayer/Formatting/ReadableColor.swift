import DomainLayer
import Foundation

/// Contrast maths for the custom accent: the colour the user picks is used as is for fills, but
/// text and icons in it must stay readable on the page, so DesignTokens derives the tint here.
extension CustomColor {
    public init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }

    /// 0xRRGGBB, each channel rounded and kept in range.
    public var hex: UInt32 {
        func byte(_ channel: Double) -> UInt32 { UInt32((min(max(channel, 0), 1) * 255).rounded()) }
        return byte(red) << 16 | byte(green) << 8 | byte(blue)
    }

    /// WCAG relative luminance, 0 (black) to 1 (white).
    public var relativeLuminance: Double {
        func channel(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }

    /// WCAG contrast ratio, 1 to 21.
    public func contrast(with other: CustomColor) -> Double {
        let (a, b) = (relativeLuminance, other.relativeLuminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// This colour, mixed toward black on a light background or toward white on a dark one in
    /// small steps, until it reaches `ratio` against `background`. Unchanged when it already does,
    /// so a well-chosen colour keeps its exact shade.
    public func readable(on background: CustomColor, ratio: Double = 4.5) -> CustomColor {
        let target: Double = background.relativeLuminance > 0.18 ? 0 : 1
        var color = self
        var step = 0.0
        while color.contrast(with: background) < ratio && step < 1 {
            step = min(step + 0.02, 1)
            color = CustomColor(red: red + (target - red) * step, green: green + (target - green) * step,
                                blue: blue + (target - blue) * step)
        }
        return color
    }
}
