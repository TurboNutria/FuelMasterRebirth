//
//  ReviewRequestPolicy.swift
//  ECISupermarket
//
//  Copyright © 2025 El Corte Inglés. All rights reserved.
//

import Foundation

/// Local to this installation. No station IDs, prices or locations are stored.
@MainActor
struct ReviewRequestPolicy {
  let defaults: UserDefaults
  let version: String

  private static let day: TimeInterval = 24 * 60 * 60
  private static let requiredChecks = 3

  /// Count at most one successful price lookup per 24 hours, even across launches.
  func recordPriceCheck(at now: Date = .now) -> Bool {
    let count = defaults.integer(forKey: "review.checkCount")
    let last = defaults.object(forKey: "review.lastCheck") as? Date ?? .distantPast
    if count < Self.requiredChecks, now.timeIntervalSince(last) >= Self.day {
      defaults.set(now, forKey: "review.lastCheck")
      defaults.set(count + 1, forKey: "review.checkCount")
    }
    return isEligible(at: now)
  }

  /// Recheck after the pause in case another window got there first. StoreKit doesn't tell
  /// us whether it displayed anything, so every attempt starts the cooldown.
  func claimRequest(at now: Date = .now) -> Bool {
    guard isEligible(at: now) else { return false }
    defaults.set(now, forKey: "review.lastRequest")
    defaults.set(version, forKey: "review.lastVersion")
    defaults.set(0, forKey: "review.checkCount")
    return true
  }

  private func isEligible(at now: Date) -> Bool {
    guard !version.isEmpty, version != defaults.string(forKey: "review.lastVersion"),
          defaults.integer(forKey: "review.checkCount") >= Self.requiredChecks else { return false }
    guard let last = defaults.object(forKey: "review.lastRequest") as? Date else { return true }
    // At most two attempts in any 365 days, even with frequent releases.
    return now.timeIntervalSince(last) >= 183 * Self.day
  }
}
