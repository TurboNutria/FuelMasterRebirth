//
//  ReviewRequestPolicyTests.swift
//  ECISupermarket
//
//  Copyright © 2025 El Corte Inglés. All rights reserved.
//

import Foundation
import Testing
@testable import ViewLayer

@MainActor
@Suite("App Store review requests")
struct ReviewRequestPolicyTests {
  private let day: TimeInterval = 24 * 60 * 60
  private let start = Date(timeIntervalSince1970: 1_800_000_000)

  @Test func requiresThreeSpacedPriceChecksAcrossLaunches() throws {
    let suite = "tests.\(UUID())"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let policy = ReviewRequestPolicy(defaults: defaults, version: "2.0")

    #expect(!policy.recordPriceCheck(at: start))
    #expect(!policy.recordPriceCheck(at: start + day - 1))
    #expect(!policy.recordPriceCheck(at: start + day))
    #expect(!policy.recordPriceCheck(at: start + 2 * day - 1))

    let relaunched = ReviewRequestPolicy(defaults: defaults, version: "2.0")
    #expect(relaunched.recordPriceCheck(at: start + 2 * day))
    // If the user kept browsing, the next quiet opportunity is still available.
    #expect(relaunched.recordPriceCheck(at: start + 2 * day + 30))
    #expect(relaunched.claimRequest(at: start + 2 * day + 33))
    #expect(!policy.claimRequest(at: start + 2 * day + 33))
  }

  @Test func requiresFreshEngagementANewVersionAndSixMonthsBetweenAttempts() throws {
    let suite = "tests.\(UUID())"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let policy = ReviewRequestPolicy(defaults: defaults, version: "2.0")
    #expect(!policy.recordPriceCheck(at: start - 2 * day))
    #expect(!policy.recordPriceCheck(at: start - day))
    #expect(policy.recordPriceCheck(at: start))
    #expect(policy.claimRequest(at: start))

    let update = ReviewRequestPolicy(defaults: defaults, version: "2.1")
    #expect(!update.recordPriceCheck(at: start + day))
    #expect(!update.recordPriceCheck(at: start + 2 * day))
    #expect(!update.recordPriceCheck(at: start + 183 * day - 1))
    #expect(!policy.recordPriceCheck(at: start + 183 * day))
    #expect(update.recordPriceCheck(at: start + 183 * day))
    #expect(update.claimRequest(at: start + 183 * day))

    let next = ReviewRequestPolicy(defaults: defaults, version: "2.2")
    #expect(!next.recordPriceCheck(at: start + 400 * day))
    #expect(!next.recordPriceCheck(at: start + 401 * day))
    #expect(next.recordPriceCheck(at: start + 402 * day))
  }
}
