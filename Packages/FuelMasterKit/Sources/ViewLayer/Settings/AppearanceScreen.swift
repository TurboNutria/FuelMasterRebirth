import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// Apariencia (canvas: "Apariencia"): app colour, price colours and light / dark.
struct AppearanceScreen: View {
    let viewModel: SettingsViewModel

    var body: some View {
        SettingsList {
            SettingsSection(Text("Color de la app", bundle: .module), spacingAbove: 12) {
                AccentSwatches(selection: viewModel.settings.accent) { accent in
                    Task { await viewModel.setAccent(accent) }
                }
            }
            SettingsSection(Text("Colores de precio", bundle: .module)) {
                ForEach(PriceScale.allCases, id: \.self) { scale in
                    PriceScaleRow(scale: scale, isSelected: viewModel.settings.priceScale == scale) {
                        Task { await viewModel.setPriceScale(scale) }
                    }
                }
            }
            SettingsSection(Text("Aspecto", bundle: .module)) {
                Picker(selection: Binding(get: { viewModel.settings.appearance },
                                          set: { appearance in Task { await viewModel.setAppearance(appearance) } })) {
                    ForEach(Appearance.allCases, id: \.self) { $0.name.tag($0) }
                } label: {
                    Text("Aspecto", bundle: .module)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
        }
        .navigationTitle(Text("Apariencia", bundle: .module))
    }
}

/// Six presets and the system colour picker; the ring marks the chosen one.
struct AccentSwatches: View {
    let selection: AccentChoice
    let onSelect: (AccentChoice) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AccentPreset.allCases, id: \.self) { preset in
                swatch(.preset(preset))
                Spacer(minLength: 0)
            }
            place {
                ColorPicker(selection: customColor, supportsOpacity: false) {
                    Text("Personalizado", bundle: .module)
                }
                .labelsHidden()
                if case .custom = selection { ring(for: selection) }
            }
            .layoutPriority(1)
        }
        .padding(.vertical, 4)
    }

    private func swatch(_ choice: AccentChoice) -> some View {
        Button {
            onSelect(choice)
        } label: {
            place {
                Circle().fill(AccentColors.colors(for: choice).fill).padding(4)
                if choice == selection { ring(for: choice) }
            }
        }
        .buttonStyle(.plain)
        .layoutPriority(1)
        .accessibilityLabel(Text(choice.name))
        .accessibilityAddTraits(choice == selection ? .isSelected : [])
    }

    /// The ring's size, so the first and the last line up with the text in the other rows: 40 pt, or
    /// less where seven don't fit, as in the iPad's panel. The tap area reaches 2 pt past it.
    private func place(@ViewBuilder _ content: () -> some View) -> some View {
        ZStack { content() }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 40)
            .contentShape(.circle.inset(by: -2))
    }

    private func ring(for choice: AccentChoice) -> some View {
        Circle().strokeBorder(AccentColors.colors(for: choice).fill, lineWidth: 2.5)
    }

    private var currentCustom: CustomColor {
        if case .custom(let rgb) = selection { return rgb }
        return CustomColor(red: 0.043, green: 0.478, blue: 0.463)
    }

    private var customColor: Binding<Color> {
        Binding(get: { Color(currentCustom) }, set: { color in
            let resolved = color.resolve(in: EnvironmentValues())
            onSelect(.custom(CustomColor(red: Double(resolved.red), green: Double(resolved.green), blue: Double(resolved.blue))))
        })
    }
}

/// One price scale: its name over the three sample chips, and a check.
struct PriceScaleRow: View {
    let scale: PriceScale
    let isSelected: Bool
    let onSelect: () -> Void

    @Environment(\.accentColors) private var accent

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(scale.name)
                        .foregroundStyle(ColorTokens.textPrimary)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 16) { chips }
                        VStack(alignment: .leading, spacing: 4) { chips }
                    }
                    .environment(\.priceScale, scale)
                    .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "checkmark")
                    .fontWeight(.semibold)
                    .foregroundStyle(accent.tint)
                    .opacity(isSelected ? 1 : 0)
            }
            // The whole row selects, not only the name and the chips.
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder private var chips: some View {
        PriceChip(amount: Decimal(string: "1.859"), level: .cheap, style: .text)
        PriceChip(amount: Decimal(string: "1.929"), level: .average, style: .text)
        PriceChip(amount: Decimal(string: "2.019"), level: .expensive, style: .text)
    }
}
