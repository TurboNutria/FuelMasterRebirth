import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// Ajustes (canvas: "Ajustes"): fuel and tank, appearance, language, the province used without
/// location, and the data source. No footnotes: each row says what it is.
public struct SettingsScreen: View {
    let viewModel: SettingsViewModel

    public init(viewModel: SettingsViewModel) {
        self.viewModel = viewModel
    }

    /// Pages are pushed by value on this stack. A plain `NavigationLink` in the split view's
    /// sidebar went to the detail column instead, over the map with no way back (iPad QA, 2026-11-20).
    @State private var path: [SettingsPage] = []
    /// How far an iPad window's buttons reach from its edge. The title keeps clear of them by hand, as it
    /// scrolls: see `besideWindowButtons()`.
    @State private var windowButtons: CGFloat = 0
    @Environment(\.isInPanel) private var isInPanel
    @Environment(\.sidebarCoat) private var sidebarCoat

    public var body: some View {
        NavigationStack(path: $path) {
            SettingsList {
                // The same title as the other tabs, at the same height. The system large title sat oddly
                // and pushed things down in the side panel (QA on the Duo, 2026-10-29).
                ScreenTitle(Text("Ajustes", bundle: .module))
                    .padding(.leading, max(4, windowButtons - Metrics.signMargin))
                    .frame(minHeight: 48)
                    .padding(.top, 6)
                SettingsSection(Text("Tu coche", bundle: .module), spacingAbove: 14) {
                    FuelRow(product: viewModel.settings.product) { product in
                        Task { await viewModel.select(product) }
                    }
                    TankSizeRow(size: viewModel.settings.tankSize, unit: viewModel.settings.product.unit) { size in
                        Task { await viewModel.setTankSize(size) }
                    }
                }
                SettingsSection(nil) {
                    SettingsPageLink { path.append(.appearance) } label: {
                        LabeledContent {
                            Text(verbatim: "\(String(localized: viewModel.settings.accent.name)) · \(String(localized: viewModel.settings.priceScale.name))")
                                .settingsValue()
                        } label: {
                            Text("Apariencia", bundle: .module)
                        }
                    }
                    LanguageRow()
                    SettingsPageLink { path.append(.province) } label: {
                        LabeledContent {
                            if let name = viewModel.defaultProvinceName { Text(name).settingsValue() }
                        } label: {
                            Text("Provincia sin ubicación", bundle: .module)
                        }
                    }
                    SettingsPageLink { path.append(.legal) } label: {
                        Text("Fuente y aviso legal", bundle: .module)
                    }
                    if let url = URL(string: "https://apps.apple.com/app/id1614830854?action=write-review") {
                        Link(destination: url) {
                            HStack(spacing: 12) {
                                Text("Valorar FuelMaster", bundle: .module)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: "arrow.up.forward")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(ColorTokens.textSecondary)
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .padding(.vertical, -6)
                    }
                }
            }
            .fadesAtTop()
            .screenBackdrop()
            .onGeometryChange(for: CGFloat.self) { $0.containerCornerInsets.topLeading.width } action: { windowButtons = $0 }
            #if os(iOS)
            .toolbarVisibility(.hidden, for: .navigationBar)
            #endif
            .navigationDestination(for: SettingsPage.self) { page in
                Group {
                    switch page {
                    case .appearance:
                        AppearanceScreen(viewModel: viewModel)
                    case .province:
                        ProvincePicker(provinces: viewModel.provinces, selection: viewModel.settings.defaultProvinceID) { id in
                            Task { await viewModel.setDefaultProvince(id) }
                        }
                    case .legal:
                        LegalScreen(viewModel: viewModel)
                    }
                }
                .fadesAtTop()
                .screenBackdrop()
                // Pushed pages don't inherit it, and would draw a page of their own over the panel.
                .environment(\.isInPanel, isInPanel)
                .background { sidebarCoat?.ignoresSafeArea() }
                // In the split view's sidebar the pushed page got a second panel toggle; the
                // map's own button already does that.
                .toolbar(removing: .sidebarToggle)
            }
        }
    }
}

extension View {
    /// A row's value ("Naranja · Semáforo", "Madrid"). LabeledContent's own grey is the system
    /// secondary label, about 3.4:1 on the page's #FAFAFA; this one is 6:1.
    func settingsValue() -> some View {
        foregroundStyle(ColorTokens.textSecondary)
    }
}

/// The pages Ajustes opens.
enum SettingsPage: Hashable {
    case appearance, province, legal
}

/// A row that opens a page: a button with the disclosure chevron a `NavigationLink` would draw.
struct SettingsPageLink<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: Label

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                label
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// "Combustible  Diésel ⌄". Not a bare picker, which outside a `List` is only as wide as its value,
/// with room around it: this one opens from the whole row past its name.
struct FuelRow: View {
    let product: Product
    let onSelect: (Product) -> Void

    var body: some View {
        LabeledContent {
            Menu {
                FuelPicker(product: product, onSelect: onSelect)
            } label: {
                FuelRowValue(product: product)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            // 44 pt to tap, without making the row taller than the others.
            .padding(.vertical, -6)
            .accessibilityLabel(Text("Combustible", bundle: .module))
            .accessibilityValue(Text(product.displayName))
        } label: {
            Text("Combustible", bundle: .module).accessibilityHidden(true)
        }
    }
}

private struct FuelRowValue: View {
    let product: Product

    @Environment(\.accentColors) private var accent
    /// The side the row puts its value on.
    @Environment(\.multilineTextAlignment) private var side

    var body: some View {
        Label { Text(product.displayName) } icon: { Image(systemName: "chevron.down") }
            .labelStyle(.trailingIcon)
            .foregroundStyle(accent.tint)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: side == .trailing ? .trailing : .leading)
            .contentShape(.rect)
    }
}

/// "Depósito  55 l  − +": type it or step it, up to 150.
struct TankSizeRow: View {
    let size: Decimal
    let unit: QuantityUnit
    let onChange: (Decimal) -> Void

    @Environment(\.displayFormat) private var format
    @FocusState private var isFocused: Bool
    /// Room for three digits, growing with the text size.
    @ScaledMetric(relativeTo: .body) private var fieldWidth: CGFloat = 52

    var body: some View {
        LabeledContent {
            HStack(spacing: 8) {
                TextField(value: Binding(get: { NSDecimalNumber(decimal: size).intValue },
                                         set: { onChange(Decimal($0)) }),
                          format: .number) {
                    Text("Depósito", bundle: .module)
                }
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: fieldWidth)
                .focused($isFocused)
                #if os(iOS)
                .keyboardType(.numberPad)
                #endif
                Text(unit == .kilogram ? "kg" : "l")
                    .foregroundStyle(ColorTokens.textSecondary)
                Stepper {
                    Text("Depósito", bundle: .module)
                } onIncrement: {
                    onChange(size + 1)
                } onDecrement: {
                    onChange(size - 1)
                }
                .labelsHidden()
                // A stepper built from actions has no value of its own for VoiceOver to read.
                .accessibilityValue(Text(format.quantity(size, unit: unit)))
            }
        } label: {
            Text("Depósito", bundle: .module)
        }
        .toolbar {
            if isFocused {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(String(localized: "Hecho", bundle: .module)) { isFocused = false }
                }
            }
        }
    }
}

/// "Idioma  Español": the language is per app in the system Settings, so this opens them.
struct LanguageRow: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            #if os(iOS)
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            #endif
        } label: {
            LabeledContent {
                Text(Locale.current.localizedString(forLanguageCode: Locale.current.language.languageCode?.identifier ?? "es")?
                    .capitalized(with: Locale.current) ?? "")
                    .settingsValue()
            } label: {
                Text("Idioma", bundle: .module).foregroundStyle(ColorTokens.textPrimary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// The province used when location is off: in Ajustes and at the end of onboarding.
struct ProvincePicker: View {
    let provinces: [Province]
    let selection: ProvinceID?
    let onSelect: (ProvinceID) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accentColors) private var accent
    @State private var filter = ""

    var body: some View {
        SettingsList {
            if !filtered.isEmpty {
                PlateRows(isLazy: true) {
                    ForEach(filtered) { row($0) }
                }
                .padding(.top, 12)
            }
        }
        .searchable(text: $filter)
        .navigationTitle(Text("Provincia", bundle: .module))
        // The welcome would give it a large title, and open the list scrolled past it.
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func row(_ province: Province) -> some View {
        Button {
            onSelect(province.id)
            dismiss()
        } label: {
            HStack {
                Text(province.name).foregroundStyle(ColorTokens.textPrimary)
                Spacer()
                if province.id == selection {
                    Image(systemName: "checkmark").foregroundStyle(accent.tint)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(province.id == selection ? .isSelected : [])
    }

    private var filtered: [Province] {
        let needle = filter.trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return provinces }
        return provinces.filter { $0.name.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }
}

extension AccentChoice {
    var name: LocalizedStringResource {
        switch self {
        case .preset(.orange): LocalizedStringResource("Naranja", bundle: .viewLayer)
        case .preset(.blue): LocalizedStringResource("Azul", bundle: .viewLayer)
        case .preset(.green): LocalizedStringResource("Verde", bundle: .viewLayer)
        case .preset(.purple): LocalizedStringResource("Morado", bundle: .viewLayer)
        case .preset(.pink): LocalizedStringResource("Rosa", bundle: .viewLayer)
        case .preset(.graphite): LocalizedStringResource("Grafito", bundle: .viewLayer)
        case .custom: LocalizedStringResource("Personalizado", bundle: .viewLayer)
        }
    }
}

extension PriceScale {
    var name: LocalizedStringResource {
        switch self {
        case .trafficLight: LocalizedStringResource("Semáforo", bundle: .viewLayer)
        case .blueOrange: LocalizedStringResource("Azul y naranja", bundle: .viewLayer)
        case .monochrome: LocalizedStringResource("Monocromo", bundle: .viewLayer)
        }
    }
}

extension Appearance {
    var name: Text {
        switch self {
        case .system: Text("Sistema", bundle: .module)
        case .light: Text("Claro", bundle: .module)
        case .dark: Text("Oscuro", bundle: .module)
        }
    }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}
