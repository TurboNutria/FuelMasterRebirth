import DomainLayer
import Foundation
import Testing
import ViewModelLayer

/// Everything a CarPlayViewModel needs, with handles on the fakes.
@MainActor
struct CarPlayHarness {
    let remote: FakeRemote
    let cache: FakeCache
    let settings: FakeSettings
    let favorites = FakeFavorites()
    let location: Channel<Coordinate>
    let locationState: LocationState
    let viewModel: CarPlayViewModel

    init(cached: [Station]? = nil, remote stations: [Station] = [], remoteError: DomainError? = nil,
         authorization: LocationAuthorization = .authorized) {
        let now = ListHarness.now
        let snapshotDate = now.addingTimeInterval(-12 * 60)
        remote = FakeRemote(snapshots: [ProvinceID("28"): ProvinceSnapshot(provinceID: ProvinceID("28"), stations: stations,
                                                                          snapshotDate: snapshotDate)],
                            error: remoteError)
        cache = FakeCache(
            stored: cached.map { [ProvinceID("28"): $0] } ?? [:],
            freshness: cached == nil ? [:] : [ProvinceID("28"): Freshness(snapshotDate: snapshotDate, fetchedAt: now)]
        )
        settings = FakeSettings()
        let channel = Channel<Coordinate>()
        location = channel
        locationState = LocationState(authorization)
        let favoriteStore = favorites
        viewModel = CarPlayViewModel(
            observeNearby: ObserveNearbyStations(cache: cache, favorites: favoriteStore, now: { now }),
            observeFavorites: ObserveFavorites(favorites: favoriteStore, cache: cache, now: { now }),
            refreshPrices: RefreshPrices(remote: remote, cache: cache, now: { now }),
            resolveProvinces: ResolveProvinces(provinces: FakeProvinces()),
            observeSettings: ObserveSettings(settings: settings),
            updateSettings: UpdateSettings(settings: settings),
            locateUser: LocateUser(location: MovingLocation(state: locationState, channel: channel)),
            toggleFavorite: ToggleFavorite(favorites: favoriteStore),
            format: DisplayFormat(locale: Locale(identifier: "es_ES")),
            locationCheckInterval: .milliseconds(10),
            now: { now }
        )
    }

    func start() -> Task<Void, Never> {
        Task { await viewModel.start() }
    }

    func waitUntil(_ condition: @MainActor (CarPlayViewModel) -> Bool) async {
        for _ in 0..<200 {
            if condition(viewModel) { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
    }
}

/// The permission, which the test can change as if the user allowed location on the iPhone.
actor LocationState {
    var authorization: LocationAuthorization
    init(_ authorization: LocationAuthorization) { self.authorization = authorization }
    func set(_ authorization: LocationAuthorization) { self.authorization = authorization }
}

/// A car on the move: the test sends each position.
struct MovingLocation: UserLocationRepository {
    let state: LocationState
    let channel: Channel<Coordinate>

    func authorization() async -> LocationAuthorization { await state.authorization }
    func requestAuthorization() async -> LocationAuthorization { await state.authorization }
    func updates() async -> AsyncStream<Coordinate> { channel.stream }
}

@Suite("CarPlay view model")
@MainActor
struct CarPlayViewModelTests {
    /// 15 stations every 200 m north of Sol; the cheapest is the furthest.
    let stations = (0..<15).map { index in
        Fixtures.station("s\(index)", diesel: "1.\(900 - index * 10)", metersNorth: Double(index + 1) * 200)
    }

    func north(_ meters: Double) -> Coordinate {
        Coordinate(latitude: Fixtures.sol.latitude + meters / 111_000, longitude: Fixtures.sol.longitude)
    }

    @Test func showsTheTwelveNearestNearestFirst() async {
        let harness = CarPlayHarness(cached: stations)
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { !$0.stations.isEmpty }

        #expect(harness.viewModel.status == .ready)
        #expect(harness.viewModel.stations.map(\.id.rawValue) == (0..<12).map { "s\($0)" })
    }

    @Test func downloadsPricesWhenNothingIsCached() async {
        let harness = CarPlayHarness(remote: stations)
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { $0.stations.count == 12 }

        #expect(harness.viewModel.stations.count == 12)
        #expect(await harness.remote.calls == 1)
    }

    @Test func nothingCachedAndNoDownloadMeansNoPrices() async {
        let harness = CarPlayHarness(remoteError: .offline)
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { $0.status == .noPrices }

        #expect(harness.viewModel.status == .noPrices)
    }

    @Test func withoutLocationItAsksForItOnThePhone() async {
        let harness = CarPlayHarness(cached: stations, authorization: .denied)
        let task = harness.start()
        defer { task.cancel() }
        await harness.waitUntil { $0.status == .needsLocation }

        #expect(harness.viewModel.status == .needsLocation)
    }

    @Test func smallMovesDoNotReloadButAKilometreDoes() async {
        let harness = CarPlayHarness(cached: stations)
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { !$0.stations.isEmpty }

        harness.location.send(north(400))
        try? await Task.sleep(for: .milliseconds(50))
        #expect(harness.viewModel.origin == Fixtures.sol)

        // 1.2 km on, the nearest is the station at 1.2 km and s0 (200 m) has dropped behind.
        harness.location.send(north(1200))
        await harness.waitUntil { $0.origin == north(1200) && $0.stations.first?.id.rawValue == "s5" }
        #expect(harness.viewModel.stations.first?.id.rawValue == "s5")
    }

    @Test func choosingAFuelChangesTheSharedSetting() async {
        let harness = CarPlayHarness(cached: stations)
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { !$0.stations.isEmpty }

        await harness.viewModel.select(.petrol95E5)
        #expect(await harness.settings.settings.product == .petrol95E5)
        await harness.waitUntil { $0.stations.first?.summary.price.product == .petrol95E5 }
        #expect(harness.viewModel.stations.first?.summary.price.product == .petrol95E5)
    }

    @Test func aFuelChosenOnThePhoneReachesTheCar() async {
        let harness = CarPlayHarness(cached: stations)
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { !$0.stations.isEmpty }

        await harness.settings.update { $0.product = .petrol95E5 }
        await harness.waitUntil { $0.product == .petrol95E5 }
        #expect(harness.viewModel.product == .petrol95E5)
    }

    @Test func theCardTogglesTheFavourite() async {
        let harness = CarPlayHarness(cached: stations)
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { !$0.stations.isEmpty }

        let id = StationID("s3")
        harness.viewModel.select(id)
        await harness.viewModel.toggleFavorite(id)
        await harness.waitUntil { $0.selectedStation?.summary.isFavorite == true }
        #expect(harness.viewModel.selectedStation?.summary.isFavorite == true)
        #expect(await harness.favorites.entries.map(\.stationID) == [id])

        await harness.viewModel.toggleFavorite(id)
        await harness.waitUntil { $0.selectedStation?.summary.isFavorite == false }
        #expect(await harness.favorites.entries.isEmpty)
    }

    @Test func aSelectionThatDropsOutOfTheTwelveIsCleared() async {
        let harness = CarPlayHarness(cached: stations)
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { !$0.stations.isEmpty }

        harness.viewModel.select(StationID("s0"))
        // 2.4 km on, s0 (200 m north) is no longer among the 12 nearest.
        harness.location.send(north(2400))
        await harness.waitUntil { $0.origin == north(2400) && $0.stations.first?.id.rawValue == "s11" }
        #expect(harness.viewModel.selectedID == nil)
    }

    @Test func allowingLocationOnThePhoneStartsTheMap() async {
        let harness = CarPlayHarness(cached: stations, authorization: .denied)
        let task = harness.start()
        defer { task.cancel() }
        await harness.waitUntil { $0.status == .needsLocation }

        await harness.locationState.set(.authorized)
        await harness.waitUntil { $0.status != .needsLocation }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { !$0.stations.isEmpty }
        #expect(harness.viewModel.status == .ready)
    }

    @Test func favouritesAreCheapestFirst() async throws {
        let harness = CarPlayHarness(cached: stations)
        for id in ["s1", "s9", "s4"] { try await harness.favorites.add(StationID(id), province: ProvinceID("28")) }
        let task = harness.start()
        defer { task.cancel() }
        await harness.waitUntil { $0.favorites.count == 3 }

        // Prices fall with the index, so s9 is the cheapest.
        #expect(harness.viewModel.favorites.map(\.id.rawValue) == ["s9", "s4", "s1"])
        #expect(harness.viewModel.hasLoadedFavorites)
    }

    @Test func aFavouriteAmongTheTwelveOpensItsCard() async throws {
        let harness = CarPlayHarness(cached: stations)
        try await harness.favorites.add(StationID("s4"), province: ProvinceID("28"))
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { !$0.stations.isEmpty && !$0.favorites.isEmpty }

        let before = harness.viewModel.stations.map(\.id)
        harness.viewModel.showFavorite(StationID("s4"))
        #expect(harness.viewModel.selectedID == StationID("s4"))
        #expect(harness.viewModel.focusRequest == 1)
        #expect(harness.viewModel.stations.map(\.id) == before)
    }

    @Test func aFarFavouriteTakesTheFurthestPinsPlace() async throws {
        let harness = CarPlayHarness(cached: stations)
        try await harness.favorites.add(StationID("s14"), province: ProvinceID("28"))
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { $0.stations.count == 12 && !$0.favorites.isEmpty }

        harness.viewModel.showFavorite(StationID("s14"))
        let ids = harness.viewModel.stations.map(\.id.rawValue)
        #expect(ids.count == 12)
        #expect(ids.last == "s14")
        #expect(!ids.contains("s11"))
        #expect(harness.viewModel.selectedStation?.id.rawValue == "s14")
    }

    @Test func removingThePinnedFavouriteUpdatesItsCard() async throws {
        let harness = CarPlayHarness(cached: stations)
        try await harness.favorites.add(StationID("s14"), province: ProvinceID("28"))
        let task = harness.start()
        defer { task.cancel() }
        harness.location.send(Fixtures.sol)
        await harness.waitUntil { $0.stations.count == 12 && !$0.favorites.isEmpty }

        harness.viewModel.showFavorite(StationID("s14"))
        await harness.viewModel.toggleFavorite(StationID("s14"))
        await harness.waitUntil { $0.selectedStation?.summary.isFavorite == false }
        #expect(harness.viewModel.selectedStation?.summary.isFavorite == false)
        #expect(harness.viewModel.favorites.isEmpty)
    }
}
