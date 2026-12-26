import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// Gasolineras (canvas: "Lista de gasolineras" and its states). Reads the view model and sends
/// intents back; the view model lives above the layouts, so nothing resets when they swap.
public struct StationListScreen: View {
    @Bindable var viewModel: StationListViewModel

    @Environment(AppRouter.self) private var router
    @Environment(\.keepsTopBar) private var keepsTopBar
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.isInPanel) private var isInPanel

    public init(viewModel: StationListViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            page
                .refreshable { await viewModel.refresh(force: true) }
                .overlay(alignment: .bottom) {
                    StatusPillStack(isUpdating: isUpdating, showsOffline: viewModel.isOfflinePillVisible,
                                    pricesDate: viewModel.pricesDate, onDismissOffline: viewModel.dismissOfflinePill)
                        .animation(.default, value: viewModel.isOfflinePillVisible)
                }
                #if os(iOS)
                .toolbarVisibility(.hidden, for: .navigationBar)
                #endif
                .navigationDestination(isPresented: router.detailPushBinding(on: .list)) {
                    DetailPane(presentation: .push)
                }
        }
        .task { await viewModel.start() }
        .onChange(of: viewModel.state.content?.rows.count) { old, new in
            // «23 gasolineras cargadas», once the first load lands.
            if old == nil, let new {
                AccessibilityNotification.Announcement(
                    String(localized: "\(new) gasolineras cargadas", bundle: .module)).post()
            }
        }
    }

    /// The fuel, the order and the filter stay on screen where there's room; elsewhere they scroll away.
    @ViewBuilder private var page: some View {
        if keepsTopBar {
            scrolling {
                VStack(alignment: .leading, spacing: 12) {
                    ListHeader(viewModel: viewModel).font(.subheadline)
                    StationListContent(viewModel: viewModel)
                }
            }
            .screenBackdrop(barIsGlass: !isInPanel) { bar }
        } else {
            scrolling {
                if verticalSizeClass == .compact {
                    // An iPhone held sideways has no room for the title; the tab switcher names the screen.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 20) { fuelMenu; Spacer(minLength: 8); CompactFilters(viewModel: viewModel) }
                        VStack(alignment: .leading, spacing: 12) { fuelMenu; CompactFilters(viewModel: viewModel) }
                    }
                    .padding(.top, 4)
                } else {
                    // Canvas "Texto muy grande": title alone, then the fuel and one filters button.
                    title.padding(.top, 8)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 20) { fuelMenu; CompactFilters(viewModel: viewModel) }
                        VStack(alignment: .leading, spacing: 12) { fuelMenu; CompactFilters(viewModel: viewModel) }
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    ListHeader(viewModel: viewModel)
                    StationListContent(viewModel: viewModel)
                }
            }
            .fadesAtTop()
            .signFadesAtBottom()
            .screenBackdrop()
        }
    }

    private func scrolling(@ViewBuilder content: () -> some View) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) { content() }
                .padding(.horizontal, Metrics.screenMargin)
                .padding(.bottom, 96)
        }
        .takesKeyboardFocus()
    }

    private var bar: some View {
        HStack(spacing: 10) {
            FuelTitleMenu(product: viewModel.product, products: viewModel.offeredProducts, onSelect: selectFuel)
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                SortMenu(sort: $viewModel.sort)
                LevelMenu(selection: $viewModel.levelFilter)
            }
            // In a panel the icon itself, not its glass, ends at the margin.
            .padding(.horizontal, isInPanel ? -9 : 6)
            .barGlass()
        }
        .besideWindowButtons()
    }

    private var title: ScreenTitle {
        ScreenTitle(Text("Gasolineras", bundle: .module))
    }

    /// A property, as it's placed in several layouts above; the menu itself is `FuelMenu`.
    private var fuelMenu: FuelMenu {
        FuelMenu(product: viewModel.product, products: viewModel.offeredProducts, onSelect: selectFuel)
    }

    private var isUpdating: Bool {
        if case .updating = viewModel.state { return true }
        return false
    }

    private func selectFuel(_ product: Product) {
        Task { await viewModel.select(product) }
    }
}
