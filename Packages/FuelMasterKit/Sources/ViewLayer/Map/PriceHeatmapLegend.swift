import DesignTokens
import SwiftUI
import ViewModelLayer

struct PriceHeatmapResult {
    let samples: MapPriceSamples
    let image: PriceHeatmapImage?
    let failed: Bool
}

struct PriceHeatmapLegend: View {
    let result: PriceHeatmapResult?
    let pricesUnavailable: Bool

    @Environment(\.displayFormat) private var format

    var body: some View {
        Group {
            if let result, let image = result.image {
                let unit = result.samples.product.unit == .litre ? "€/L" : "€/kg"
                let minimum = format.price(image.minimum)
                let maximum = format.price(image.maximum)
                VStack(spacing: 4) {
                    Text("Precio medio local", bundle: .module)
                    Capsule()
                        .fill(LinearGradient(colors: gradient(equalPrices: image.minimum == image.maximum),
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(height: 5)
                        .accessibilityHidden(true)
                    HStack(spacing: 8) {
                        Text(verbatim: minimum)
                        Text(verbatim: unit)
                        Text(verbatim: maximum)
                    }
                    .monospacedDigit()
                }
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityElement(children: .combine)
            } else if result?.failed == true || pricesUnavailable {
                Text("Mapa de calor no disponible", bundle: .module)
            } else if result != nil {
                Text("No hay suficientes gasolineras cercanas para el mapa de calor", bundle: .module)
            } else {
                Text("Preparando mapa de calor…", bundle: .module)
            }
        }
        .font(.caption)
        .foregroundStyle(ColorTokens.textPrimary)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .rect(cornerRadius: 16))
    }

    private func gradient(equalPrices: Bool) -> [Color] {
        let low = Color(red: 0.10, green: 0.45, blue: 0.85)
        let high = Color(red: 0.96, green: 0.38, blue: 0.08)
        let middle = Color(red: 0.53, green: 0.415, blue: 0.465)
        return equalPrices ? [middle, middle] : [low, high]
    }
}
