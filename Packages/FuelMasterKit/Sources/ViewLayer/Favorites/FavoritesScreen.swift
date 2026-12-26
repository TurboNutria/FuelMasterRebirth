import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// Favoritos (canvas: "Favoritos", "Favoritos vacío", iPad "Favoritos"): the cheapest favourite,
/// then the user's stations in their order with the change since yesterday. Swipe to remove;
/// Editar to reorder. Kept short on purpose: no explanatory text.
public struct FavoritesScreen: View {
    let viewModel: FavoritesViewModel

    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var isEditing = false

    public init(viewModel: FavoritesViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            page
                .refreshable { await viewModel.refresh(force: true) }
                .overlay(alignment: .bottom) {
                    if case .updating = viewModel.state { UpdatingPill().padding(.bottom, 12) }
                }
                #if os(iOS)
                .toolbarVisibility(.hidden, for: .navigationBar)
                #endif
                .navigationDestination(isPresented: router.detailPushBinding(on: .favorites)) {
                    DetailPane(presentation: .push)
                }
        }
        .task { await viewModel.start() }
    }

    /// The title and Editar stay on screen where there's room; elsewhere they scroll away.
    @ViewBuilder private var page: some View {
        if router.keepsTopBar(at: typeSize) {
            list {}
                // The title is plain text on the page, so no row may show behind it.
                .screenBackdrop(barIsGlass: false) { bar }
        } else {
            list {
                Section {
                    FavoritesHeader(viewModel: viewModel, isEditing: $isEditing)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 0, leading: Metrics.screenMargin, bottom: 0, trailing: Metrics.screenMargin))
                .listRowSeparator(.hidden)
            }
            .fadesAtTop()
            .signFadesAboveTabBar()
            .screenBackdrop()
        }
    }

    private func list(@ViewBuilder header: () -> some View) -> some View {
        List {
            header()
            FavoritesListContent(viewModel: viewModel, isEditing: isEditing)
        }
        // Rows straight on the background with hairlines, like Gasolineras.
        .listStyle(.plain)
        #if os(iOS)
        .environment(\.editMode, .constant(isEditing ? .active : .inactive))
        #endif
        .scrollContentBackground(.hidden)
    }

    private var bar: some View {
        HStack(spacing: 10) {
            ScreenTitle(Text("Favoritos", bundle: .module)).padding(.leading, 4)
            Spacer(minLength: 0)
            FavoritesEditButton(isEditing: $isEditing, isEnabled: viewModel.state.content != nil)
                .buttonStyle(BarButtonStyle())
        }
        .besideWindowButtons()
    }
}
