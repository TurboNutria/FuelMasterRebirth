import DomainLayer
import Foundation
import Testing
@testable import ViewModelLayer

@Suite("The list's sign")
struct CheapestSignTests {
    private func row(_ id: String, _ price: String, province: String = "28", average: String? = "1.900",
                     status: OpeningStatus = .alwaysOpen) -> StationListRow {
        let station = Fixtures.station(id, diesel: price, province: province)
        return StationListRow(
            summary: StationSummary(station: station, price: station.price(for: .diesel)!, level: .average, distance: 500,
                                    openingStatus: status, isFavorite: false),
            hours: HoursText.summary(for: station.hours, status: status, at: .now, format: DisplayFormat()),
            provinceAverage: average.map { Decimal(string: $0)! }
        )
    }

    private func content(_ rows: [StationListRow], sort: StationSort = .cheapest, filter: LevelFilter = .all) -> StationListContent {
        StationListContent(rows: rows, pricesDate: nil, average: nil, sort: sort, filter: filter)
    }

    @Test func theCheapestHoldsItWithItsProvincesGap() throws {
        let sign = try #require(content([row("1", "1.439"), row("2", "1.459")]).sign)
        #expect(sign.stations.map(\.id.rawValue) == ["1"])
        #expect(sign.price.amount == Decimal(string: "1.439"))
        #expect(sign.belowAverage == Decimal(string: "0.461"))
        #expect(sign.level == .cheap)
        #expect(sign.more.isEmpty)
    }

    @Test(arguments: [(StationSort.cheapest, LevelFilter.all, true), (.cheapest, .cheap, true), (.cheapest, .average, false),
                      (.cheapest, .expensive, false), (.nearest, .all, false)])
    func itNeedsTheCheapestFirstAndAllOrTheCheapOnes(sort: StationSort, filter: LevelFilter, shows: Bool) {
        #expect((content([row("1", "1.439")], sort: sort, filter: filter).sign != nil) == shows)
    }

    @Test(arguments: [(5, 5, 0), (7, 4, 3)])
    func fiveShareItAndSevenLeaveThreeBehindTheButton(tied: Int, shown: Int, more: Int) throws {
        let sign = try #require(content((1...tied).map { row("\($0)", "1.439") }).sign)
        #expect(sign.stations.count == shown)
        #expect(sign.more.count == more)
    }

    @Test func theOpenedRestIsTheBoardsFirstLineAndBelongsToItsPrice() {
        let content = content((1...7).map { row("\($0)", "1.439") } + [row("8", "1.459")]), sign = content.sign
        #expect(content.bands(under: sign, opened: nil).map(\.items.count) == [1])
        #expect(content.bands(under: sign, opened: Decimal(string: "1.439")).map(\.items.count) == [3, 1])
        // Prices were refreshed while it was open: the new cheapest price starts closed.
        #expect(content.bands(under: sign, opened: Decimal(string: "1.449")).map(\.items.count) == [1])
        #expect(content.bands(under: nil, opened: nil) == content.bands)
    }

    @Test func aTieAcrossProvincesOrNoAverageLeavesTheGapOut() throws {
        let border = try #require(content([row("1", "1.439"), row("2", "1.439", province: "45", average: "1.500")]).sign)
        #expect(border.belowAverage == nil)
        #expect(border.level == nil)
        #expect(try #require(content([row("1", "1.439", average: nil)]).sign).belowAverage == nil)
    }

    @Test func aClosedStationKeepsIt() throws {
        let sign = try #require(content([row("1", "1.439", status: .closed(opensAt: nil)), row("2", "1.459")]).sign)
        #expect(sign.stations.map(\.id.rawValue) == ["1"])
    }

    /// The order changes at once and the rows a moment later: until then the nearest isn't the cheapest.
    @Test @MainActor func switchingToTheCheapestNeverLightsTheNearest() async {
        let harness = ListHarness(cached: [Fixtures.station("near", diesel: "1.900", metersNorth: 100),
                                           Fixtures.station("cheap", diesel: "1.800", metersNorth: 2000)])
        harness.viewModel.sort = .nearest
        let task = await harness.start { $0.state.content?.rows.first?.id == StationID("near") }
        #expect(harness.viewModel.state.content?.sign == nil)
        harness.viewModel.sort = .cheapest
        #expect(harness.viewModel.state.content?.sign == nil)
        await harness.waitUntil { $0.state.content?.sign != nil }
        #expect(harness.viewModel.state.content?.sign?.stations.first?.id == StationID("cheap"))
        task.cancel()
    }
}
