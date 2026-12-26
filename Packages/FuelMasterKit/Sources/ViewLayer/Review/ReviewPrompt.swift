//
//  ReviewPrompt.swift
//  ECISupermarket
//
//  Copyright © 2025 El Corte Inglés. All rights reserved.
//

import DomainLayer
import StoreKit
import SwiftUI
import ViewModelLayer

/// Observe the selection above the different layouts. Rotating or folding can dismiss
/// a sheet without the person having finished looking at the station.
struct ReviewPrompt: ViewModifier {
  let enabled: Bool

  @Environment(AppRouter.self) private var router
  @Environment(StationDetailViewModel.self) private var detail
  @Environment(\.backdropTouch) private var touch
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.requestReview) private var requestReview
  @State private var pendingTouchCount: Int?

  private static let policy = ReviewRequestPolicy(
    defaults: .standard,
    version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
  )

  func body(content: Content) -> some View {
    content
      .onChange(of: router.selectedStationID, selectionChanged)
      .onChange(of: router.selectedTab) { pendingTouchCount = nil }
      .onChange(of: scenePhase) { pendingTouchCount = nil }
      .onChange(of: enabled) { pendingTouchCount = nil }
      .task(id: pendingTouchCount) { await requestAfterPause() }
  }

  private func selectionChanged(from previous: StationID?, to current: StationID?) {
    pendingTouchCount = nil
    guard enabled, scenePhase == .active, let previous, current == nil,
          let station = detail.state.content?.detail, station.station.id == previous,
          station.price != nil, Self.policy.recordPriceCheck() else { return }

    // Searching and “Show on map” are continuations of a task.
    guard router.selectedTab != .search, router.selectedTab != .settings, router.mapFocusID == nil else { return }
    pendingTouchCount = touch?.touchCount
  }

  private func requestAfterPause() async {
    guard let count = pendingTouchCount else { return }
    do {
      try await Task.sleep(for: .seconds(3))
    } catch {
      return
    }
    guard !Task.isCancelled, pendingTouchCount == count else { return }
    pendingTouchCount = nil
    guard touch?.touchCount == count, scenePhase == .active, router.selectedStationID == nil,
          Self.policy.claimRequest() else { return }
    requestReview()
  }
}
