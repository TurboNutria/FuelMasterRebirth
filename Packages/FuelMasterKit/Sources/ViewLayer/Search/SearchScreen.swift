import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// Buscar (canvas: "Buscar", "Sin resultados"): the search field at the top, scopes
/// Todo / Marca / Localidad / C. P., and results with the match highlighted.
public struct SearchScreen: View {
    @Bindable var viewModel: SearchViewModel

    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.keepsTopBar) private var keepsTopBar
    @Environment(\.isInPanel) private var isInPanel

    public init(viewModel: SearchViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        stack
            .task { await viewModel.start() }
    }

    /// The screen's own field under the title, in every layout. `.searchable` needs the navigation
    /// bar, which every tab hides so titles line up, so it never showed in the tabs layout; in a
    /// panel it left an empty bar and, on iPhone, a field cut off at the bottom (QA 2026-11-11, 2026-11-20).
    private var prompt: Text { Text("Marca, localidad o C. P.", bundle: .module) }

    private var stack: some View {
        NavigationStack {
            page
                #if os(iOS)
                // Hidden like the other tabs, so the title sits at the same height.
                .toolbarVisibility(.hidden, for: .navigationBar)
                #endif
                .navigationDestination(isPresented: router.detailPushBinding(on: .search)) {
                    DetailPane(presentation: .push)
                }
        }
    }

    /// The title and the field stay on screen where there's room; elsewhere they scroll away.
    @ViewBuilder private var page: some View {
        if keepsTopBar {
            scrolling {}.screenBackdrop(barIsGlass: !isInPanel) { bar }
        } else {
            scrolling {
                title.padding(.top, 8)
                SearchField(text: $viewModel.text, prompt: prompt, isInBar: false)
            }
            .fadesAtTop()
            .screenBackdrop()
        }
    }

    private func scrolling(@ViewBuilder header: () -> some View) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header()
                scopePicker
                if let summary { Text(summary).font(.footnote).foregroundStyle(ColorTokens.textSecondary) }
                results
            }
            .padding(.horizontal, Metrics.screenMargin)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.immediately)
        .takesKeyboardFocus()
    }

    private var bar: some View {
        VStack(alignment: .leading, spacing: 8) {
            title
                .padding(.leading, 4)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .besideWindowButtons()
            SearchField(text: $viewModel.text, prompt: prompt, isInBar: true)
        }
    }

    private var title: ScreenTitle {
        ScreenTitle(Text("Buscar", bundle: .module))
    }

    /// Todo / Marca / Localidad / C. P. as segments; at accessibility text sizes four segments
    /// cut their names, so it folds into a menu, as Gasolineras' sort and filter do.
    @ViewBuilder private var scopePicker: some View {
        let picker = Picker(selection: $viewModel.scope) {
            ForEach(SearchScope.allCases, id: \.self) { $0.title.tag($0) }
        } label: {
            Text("Buscar en", bundle: .module)
        }
        if typeSize.isAccessibilitySize {
            Menu {
                picker
            } label: {
                Label { viewModel.scope.title } icon: { Image(systemName: "chevron.down") }
                    .labelStyle(.trailingIcon)
            }
            .plainAccentMenu()
            .accessibilityLabel(Text("Buscar en", bundle: .module))
            .accessibilityValue(viewModel.scope.title)
        } else {
            picker.pickerStyle(.segmented)
        }
    }

    @ViewBuilder private var results: some View {
        if viewModel.isIdle {
            EmptyStateView(systemImage: "magnifyingglass",
                           title: String(localized: "Busca una gasolinera", bundle: .module),
                           message: String(localized: "Por marca, localidad o código postal.", bundle: .module))
                .padding(.top, Metrics.emptyStateTop)
        } else {
            switch viewModel.state {
            case .firstLoad:
                ProgressView()
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 80)
            case .content(let content), .updating(let content), .offline(let content, _):
                SearchResultsCard(content: content, onSelect: { router.select($0) },
                                  onToggleFavorite: { summary in Task { await viewModel.toggleFavorite(summary) } })
            case .empty(.noSearchResults(let text)):
                EmptyStateView(systemImage: "magnifyingglass",
                               title: String(localized: "Sin resultados para «\(text)»", bundle: .module),
                               message: String(localized: "Prueba con una marca, una localidad o un código postal distinto.", bundle: .module))
                    .padding(.top, Metrics.emptyStateTop)
            case .empty:
                EmptyView()
            case .failed(let error):
                FailedListView(error: error) { viewModel.retry() }
                    .padding(.top, Metrics.emptyStateTop)
            }
        }
    }

    /// «Marca «Repsol» cerca de ti · más cercanas primero»
    private var summary: String? {
        guard !viewModel.isIdle, let content = viewModel.state.content else { return nil }
        let quoted = "«\(content.text)»"
        let what: String = switch content.scope {
        case .brand:
            if let area = content.areaName {
                String(localized: "Marca \(quoted) en \(area)", bundle: .module)
            } else {
                String(localized: "Marca \(quoted) cerca de ti", bundle: .module)
            }
        case .locality: String(localized: "Localidad \(quoted)", bundle: .module)
        case .postcode: String(localized: "C. P. \(quoted)", bundle: .module)
        case .all: quoted
        }
        let order = content.sortedByDistance
            ? String(localized: "más cercanas primero", bundle: .module)
            : String(localized: "más baratas primero", bundle: .module)
        return "\(what) · \(order)"
    }
}

extension SearchScope {
    var title: Text {
        switch self {
        case .all: Text("Todo", bundle: .module)
        case .brand: Text("Marca", bundle: .module)
        case .locality: Text("Localidad", bundle: .module)
        case .postcode: Text("C. P.", bundle: .module, comment: "Postcode, short")
        }
    }
}

/// The screen's own search field, under its title: on glass in the bar, where results pass under it.
struct SearchField: View {
    @Binding var text: String
    let prompt: Text
    let isInBar: Bool

    @Environment(\.isInPanel) private var isInPanel
    @FocusState private var isFocused: Bool

    private var isGlass: Bool { isInBar && !isInPanel }
    /// The system's own colour for a prompt is under 2:1 on the glass.
    private var grey: Color { isGlass ? ColorTokens.textSecondary : ColorTokens.pageCellSecondary }

    var body: some View {
        if isGlass {
            field.barGlass()
        } else {
            field
                .background(ColorTokens.pageCell, in: .capsule)
                // The bar is 4 pt wider than the page's margins, for its glass.
                .padding(.horizontal, isInBar ? 4 : 0)
        }
    }

    private var field: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(grey)
                .accessibilityHidden(true)
            TextField(text: $text, prompt: prompt.foregroundStyle(grey)) { Text("Buscar", bundle: .module) }
                .focused($isFocused)
                .autocorrectionDisabled()
                .submitLabel(.search)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(grey)
                        // About 44 pt to tap without growing the field's layout: a 44 pt frame
                        // here made the accessibility audit see the text field as clipped.
                        .contentShape(.rect.inset(by: -12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Borrar", bundle: .module))
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: isInBar ? 48 : 44)
        // On its own the text field only takes the taps on its line of text.
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
    }
}

struct SearchResultsCard: View {
    let content: SearchContent
    let onSelect: (StationID) -> Void
    let onToggleFavorite: (StationSummary) -> Void

    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(content.rows) { row in
                Button {
                    onSelect(row.id)
                } label: {
                    StationRow(row.summary, hours: row.hours,
                               highlight: SearchHighlight(text: content.text, match: row.hit.match))
                }
                .buttonStyle(.plain)
                .stationRowActions(row.summary.station, isFavorite: row.summary.isFavorite) {
                    onToggleFavorite(row.summary)
                }
                .stationContextMenu(row.summary, hours: row.hours, isFavorite: row.summary.isFavorite,
                                    onToggleFavorite: { onToggleFavorite(row.summary) },
                                    onOpen: { onSelect(row.id) })
                if row.id != content.rows.last?.id {
                    RowSeparator()
                }
            }
        }
    }
}

extension AppRouter {
    /// Pushes the detail on a tab's own stack (tabs layout, open Duo's left half).
    /// A "closed" written back while the push is no longer shown (the layout changed and the
    /// stack popped it) is ignored, so the station stays open in the new layout.
    func detailPushBinding(on tab: AppTab) -> Binding<Bool> {
        Binding(get: { self.pushesDetail(on: tab) },
                set: { if $0 || self.pushesDetail(on: tab) { self.isDetailPresented = $0 } })
    }

    /// The sheet beside the map, with the same rule as the push.
    var detailBesideMapBinding: Binding<Bool> {
        Binding(get: { self.presentsDetailBesideMap },
                set: { if $0 || self.presentsDetailBesideMap { self.isDetailPresented = $0 } })
    }

    /// The inspector only closes from its own Cerrar button. Every "closed" SwiftUI writes back
    /// comes from the inspector going away as the window resizes (into the narrow panes or the
    /// tabs), and it closed the station (iPad QA, 2026-11-20).
    var detailInspectorBinding: Binding<Bool> {
        Binding(get: { self.presentsDetailBesideMap },
                set: { if $0 { self.isDetailPresented = true } })
    }
}
