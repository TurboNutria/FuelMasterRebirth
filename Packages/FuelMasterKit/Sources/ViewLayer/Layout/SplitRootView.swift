import DesignTokens
import DomainLayer
import SwiftUI
import ViewModelLayer

/// `.split` (iPad, Mac, open Duo): the map is always visible and the tabs switch the panel.
///
/// Wide screens (iPad, Mac) use a NavigationSplitView with the detail in an inspector. Narrower
/// regular-width screens (the open iPhone Duo, an iPad window in split screen) get a panel of our own
/// over half of the map, and the detail over the other half: there, a 300 pt sidebar plus a 300 pt
/// inspector don't fit, and UIKit's split-view solver ran out of memory and crashed (QA on the Duo,
/// 2026-10-29). In portrait both halves span the available height, even when the hinge runs
/// across the display.
struct SplitRootView: View {
    /// Room for sidebar, inspector and some map (300 + 300 + 300).
    static let inspectorWidth: CGFloat = 900

    @Bindable var router: AppRouter

    @State private var fold: FoldLine?
    @State private var size: CGSize = .zero

    var body: some View {
        Group {
            if let fold, fold.axis == .horizontal, size.width > size.height {
                StackedPanes(router: router, fold: fold.frame)
            } else if usesTwoPanes {
                CollapsiblePanes(router: router, panelWidth: panelWidth, detailInPane: true)
            } else {
                NavigationSplitView(columnVisibility: columnVisibility) {
                    PanelColumn(router: router)
                        // The system's sidebar is the glass, over the map.
                        .background { PanelCoat.sidebar.ignoresSafeArea() }
                        .environment(\.sidebarCoat, .sidebar)
                        .navigationSplitViewColumnWidth(min: 340, ideal: 380, max: 440)
                        .toolbar(removing: .sidebarToggle)
                } detail: {
                    MapPane()
                        .inspector(isPresented: router.detailInspectorBinding) {
                            NavigationStack { DetailPane(presentation: .inspector) }
                                .inspectorColumnWidth(min: 300, ideal: 340, max: 400)
                        }
                }
            }
        }
        // Read on the container, whose size the panes can't change (pinning the split view's
        // column to a measured width made it re-lay out forever).
        .background { FoldReader(fold: $fold) }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
    }

    /// The sidebar follows the same collapsed state as the panel of our own.
    private var columnVisibility: Binding<NavigationSplitViewVisibility> {
        Binding(get: { router.isPanelCollapsed ? .detailOnly : .all },
                set: { router.isPanelCollapsed = $0 == .detailOnly })
    }

    /// Before the first measurement the width is 0, which would pick the two panes for a frame;
    /// that's harmless, and it never starts a split view that can't fit.
    private var usesTwoPanes: Bool { fold != nil || size.width < Self.inspectorWidth }

    /// Align to a vertical hinge. On a portrait Duo, share the narrower width evenly.
    private var panelWidth: CGFloat {
        let halfWidth = (size.width / 2).rounded()
        if let fold { return fold.axis == .vertical ? fold.frame.minX : halfWidth }
        return max(300, halfWidth)
    }
}
