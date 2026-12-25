import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// Gasolineras below its header, for each screen state: the spinner, the rows, why it's empty,
/// or what failed.
struct StationListContent: View {
    let viewModel: StationListViewModel

    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The sign's price once "N más" has shown the rest of its stations.
    @State private var opened: Decimal?

    var body: some View {
        switch viewModel.state {
        case .firstLoad:
            ProgressView()
                .controlSize(.large)
                .frame(maxWidth: .infinity)
                .padding(.top, 120)
                .accessibilityLabel(Text("Cargando gasolineras", bundle: .module))
        case .content(let content), .updating(let content), .offline(let content, _):
            stations(content)
        case .empty(let reason):
            EmptyListView(reason: reason, showsMapAction: router.layoutMode.hasMapTab,
                          onShowMap: showMap, onShowAll: showAllLevels)
                .padding(.top, Metrics.emptyStateTop)
        case .failed(let error):
            FailedListView(error: error, onRetry: retry)
                .padding(.top, Metrics.emptyStateTop)
        }
    }

    /// The cheapest on a lit sign, and the rest under it. What's drawn goes by the order the rows came
    /// in, not the one just picked: they catch up a moment later.
    private func stations(_ content: ViewModelLayer.StationListContent) -> some View {
        let sign = content.sign, bands = content.bands(under: sign, opened: opened)
        return VStack(spacing: 12) {
            if let sign {
                CheapestSignView(sign: sign, isOpened: opened == sign.price.amount,
                                 onOpenRest: { withAnimation(.snappy) { opened = sign.price.amount } },
                                 onSelect: select, onToggleFavorite: toggleFavorite)
                    .padding(.horizontal, Metrics.signMargin - Metrics.screenMargin)
            }
            // The board needs a price column beside the rows: by distance, or at accessibility
            // text sizes, the plain rows stay.
            if content.sort == .cheapest, !typeSize.isAccessibilitySize {
                PriceBoard(bands: bands, unfolded: opened, onSelect: select, onToggleFavorite: toggleFavorite)
            } else {
                StationCard(rows: bands.flatMap(\.items), onSelect: select, onToggleFavorite: toggleFavorite)
            }
        }
    }

    private func select(_ station: StationID) {
        router.select(station)
    }

    private func toggleFavorite(_ summary: StationSummary) {
        Task { await viewModel.toggleFavorite(summary) }
    }

    private func showMap() {
        router.selectedTab = .map
    }

    private func showAllLevels() {
        viewModel.levelFilter = .all
    }

    private func retry() {
        Task { await viewModel.refresh(force: true) }
    }
}
