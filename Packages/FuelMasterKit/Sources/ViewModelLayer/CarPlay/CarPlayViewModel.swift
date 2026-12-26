import DomainLayer
import Foundation
import Observation
import OSLog

/// The car's loading steps, kept by the phone so a CarPlay session can be read back afterwards.
private let log = Logger(subsystem: "com.turbonutria.FuelMaster", category: "carplay")

/// One pin on CarPlay's Cerca map.
public struct CarPlayStation: Sendable, Equatable, Identifiable {
    public let summary: StationSummary
    public let hours: HoursSummary

    public var id: StationID { summary.station.id }
}

public enum CarPlayStatus: Sendable, Equatable {
    /// No position or no prices yet.
    case loading
    /// Location isn't allowed, and CarPlay can't show the prompt: the user allows it on the iPhone.
    case needsLocation
    /// Nothing cached and the download failed.
    case noPrices
    case ready
}

/// CarPlay's Cerca and Favoritas (Bear note 06, "CarPlay"): the 12 stations nearest the car, the
/// selected one's card, its favourite toggle, the shared fuel, and the favourites cheapest first.
/// Plain values only, so CarPlayLayer just turns them into templates.
@MainActor @Observable
public final class CarPlayViewModel {
    /// What a `CPPointOfInterestTemplate` takes.
    public static let stationCount = 12
    /// How far to look for the nearest 12. Wide enough for the countryside; the area's provinces
    /// are loaded as on the map.
    public static let searchRadius: Double = 20_000
    /// The car reloads after moving about this far, not on every location update (approved 2026-12-17).
    public static let reloadDistance: Double = 1000

    public private(set) var product: Product = .diesel
    public private(set) var priceScale: PriceScale = Settings.default.priceScale
    public private(set) var stations: [CarPlayStation] = []
    public private(set) var selectedID: StationID?
    /// The favourites with a price for the fuel, cheapest first (the phone keeps the user's order).
    public private(set) var favorites: [CarPlayStation] = []
    /// False until the favourites have loaded, so the list doesn't flash "no favourites".
    public private(set) var hasLoadedFavorites = false
    /// Goes up each time the view model asks the screen to show Cerca with `selectedID`'s card open
    /// (a tapped favourite).
    public private(set) var focusRequest = 0
    /// Where the stations were loaded around.
    public private(set) var origin: Coordinate?

    private var result: NearbyResult?
    /// A favourite opened from Favoritas that isn't among the 12 nearest: it takes the furthest's place.
    private var pinned: CarPlayStation?
    private var tankSize: Decimal = Settings.default.tankSize
    /// Favourites' provinces already asked for, so a failing one isn't retried in a loop.
    private var requestedProvinces: Set<ProvinceID> = []
    private var provinces: [ProvinceID] = []
    private var isRefreshing = false
    private var refreshFailed = false
    private var locationDenied = false
    @ObservationIgnored private var observation: Task<Void, Never>?
    @ObservationIgnored private var favoritesObservation: Task<Void, Never>?

    private let observeNearby: ObserveNearbyStations
    private let observeFavorites: ObserveFavorites
    private let refreshPrices: RefreshPrices
    private let resolveProvinces: ResolveProvinces
    private let observeSettings: ObserveSettings
    private let updateSettings: UpdateSettings
    private let locateUser: LocateUser
    private let toggleFavorite: ToggleFavorite
    private let rememberArea: RememberArea?
    private let format: DisplayFormat
    private let locationCheckInterval: Duration
    private let now: @Sendable () -> Date

    /// `locationCheckInterval`: how often to look again while location isn't allowed, since the user
    /// allows it on the iPhone and nothing tells the car.
    public init(observeNearby: ObserveNearbyStations, observeFavorites: ObserveFavorites, refreshPrices: RefreshPrices,
                resolveProvinces: ResolveProvinces, observeSettings: ObserveSettings, updateSettings: UpdateSettings,
                locateUser: LocateUser, toggleFavorite: ToggleFavorite, rememberArea: RememberArea? = nil,
                format: DisplayFormat = DisplayFormat(), locationCheckInterval: Duration = .seconds(3),
                now: @escaping @Sendable () -> Date = { .now }) {
        self.observeNearby = observeNearby
        self.observeFavorites = observeFavorites
        self.refreshPrices = refreshPrices
        self.resolveProvinces = resolveProvinces
        self.observeSettings = observeSettings
        self.updateSettings = updateSettings
        self.locateUser = locateUser
        self.toggleFavorite = toggleFavorite
        self.rememberArea = rememberArea
        self.format = format
        self.locationCheckInterval = locationCheckInterval
        self.now = now
    }

    // MARK: State

    public var status: CarPlayStatus {
        if locationDenied { return .needsLocation }
        if result?.freshness != nil { return .ready }
        if refreshFailed, !isRefreshing { return .noPrices }
        return .loading
    }

    /// The fuels the picker offers: those sold around the car, plus the chosen one.
    public var offeredProducts: [Product] {
        Product.offered(from: result?.availableProducts ?? [], chosen: product)
    }

    public var selectedStation: CarPlayStation? {
        stations.first { $0.id == selectedID }
    }

    // MARK: Intents

    /// Runs while CarPlay is connected.
    public func start() async {
        let settings = await observeSettings.current()
        product = settings.product
        priceScale = settings.priceScale
        tankSize = settings.tankSize
        log.notice("start: \(settings.product.rawValue, privacy: .public)")
        observeFavoriteStations()
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.watchSettings() }
            group.addTask { await self.watchLocation() }
        }
        observation?.cancel()
        favoritesObservation?.cancel()
    }

    /// A pin was tapped, or the card was closed (nil).
    public func select(_ id: StationID?) {
        selectedID = id
    }

    /// A favourite was tapped in Favoritas: Cerca shows it with its card open. If it isn't among
    /// the 12 nearest, it takes the furthest one's place.
    public func showFavorite(_ id: StationID) {
        guard let favorite = favorites.first(where: { $0.id == id }) else { return }
        pinned = favorite
        selectedID = id
        rebuildStations()
        focusRequest += 1
    }

    public func select(_ product: Product) async {
        guard product != self.product else { return }
        self.product = product
        pinned = nil
        observe()
        observeFavoriteStations()
        // The setting is shared, so the phone and the watch follow.
        await updateSettings { $0.product = product }
    }

    /// "Añadir a favoritas" / "Quitar de favoritas" on the card. The nearby stream re-emits with the
    /// new state.
    public func toggleFavorite(_ id: StationID) async {
        guard let station = (stations + favorites).first(where: { $0.id == id })?.summary.station else { return }
        _ = try? await toggleFavorite(id, province: station.provinceID)
    }

    /// "Reintentar", or a forced reload. Refreshes only stale provinces unless forced.
    public func refresh(force: Bool = false) async {
        guard !provinces.isEmpty else { return }
        isRefreshing = true
        let outcome = await refreshPrices(provinces, force: force)
        isRefreshing = false
        log.notice("refresh: updated \(outcome.updated.count), skipped \(outcome.skipped.count), failed \(outcome.failed.count)")
        refreshFailed = outcome.updated.isEmpty && outcome.skipped.isEmpty && !outcome.failed.isEmpty
        await reload()
    }

    // MARK: Loading

    private func move(to coordinate: Coordinate) async {
        origin = coordinate
        pinned = nil
        observeFavoriteStations()
        await rememberArea?(coordinate)
        let span = 2 * Self.searchRadius / 111_000
        let longitudeSpan = span / max(cos(coordinate.latitude * .pi / 180), 0.1)
        provinces = await resolveProvinces(viewport: MapViewport(center: coordinate, latitudeDelta: span,
                                                                 longitudeDelta: longitudeSpan))
        log.notice("moved: provinces \(self.provinces.map(\.rawValue).joined(separator: ","), privacy: .public)")
        observe()
        await refresh()
    }

    private var request: NearbyRequest? {
        guard let origin, !provinces.isEmpty else { return nil }
        return NearbyRequest(provinces: provinces, area: .radius(center: origin, meters: Self.searchRadius),
                             product: product, sort: .nearest, origin: origin)
    }

    private func observe() {
        observation?.cancel()
        guard let request else { return }
        observation = Task { [observeNearby] in
            for await result in observeNearby(request) {
                guard !Task.isCancelled else { return }
                apply(result, for: request)
            }
        }
    }

    /// One-off read after a refresh, so a save that lands before the stream subscribes isn't missed.
    private func reload() async {
        guard let request else { return }
        do {
            apply(try await observeNearby.load(request), for: request)
        } catch {
            log.error("reload failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func apply(_ result: NearbyResult, for request: NearbyRequest) {
        guard request == self.request else { return }
        log.notice("result: \(result.stations.count) stations, fresh \(result.freshness != nil)")
        self.result = result
        rebuildStations()
    }

    /// The 12 nearest, with a pinned favourite in place of the furthest when it isn't among them.
    private func rebuildStations() {
        var next = (result?.stations ?? []).prefix(Self.stationCount).map(station)
        if let pinned, !next.contains(where: { $0.id == pinned.id }) {
            if next.count == Self.stationCount { next.removeLast() }
            next.append(pinned)
        }
        if next != stations { stations = next }
        if let selectedID, !next.contains(where: { $0.id == selectedID }) { self.selectedID = nil }
    }

    private func station(_ summary: StationSummary) -> CarPlayStation {
        CarPlayStation(summary: summary, hours: HoursText.summary(
            for: summary.station.hours, status: summary.openingStatus, at: now(), format: format))
    }

    // MARK: Favourites

    private func observeFavoriteStations() {
        favoritesObservation?.cancel()
        let request = FavoritesRequest(product: product, tankSize: tankSize, origin: origin)
        favoritesObservation = Task { [observeFavorites] in
            for await result in observeFavorites(request) {
                guard !Task.isCancelled else { return }
                await applyFavorites(result)
            }
        }
    }

    private func applyFavorites(_ result: FavoritesResult) async {
        favorites = result.items.compactMap(\.summary)
            .sorted { $0.price.amount < $1.price.amount }
            .map(station)
        hasLoadedFavorites = true
        if let current = pinned {
            // Keep the pinned card's favourite button right after it's toggled.
            pinned = favorites.first { $0.id == current.id } ?? station(StationSummary(
                station: current.summary.station, price: current.summary.price, level: current.summary.level,
                distance: current.summary.distance, openingStatus: current.summary.openingStatus, isFavorite: false))
            rebuildStations()
        }
        // A favourite outside the loaded provinces loads its province, once.
        let missing = result.missingProvinces.filter { !requestedProvinces.contains($0) }
        guard !missing.isEmpty else { return }
        requestedProvinces.formUnion(missing)
        _ = await refreshPrices(missing)
    }

    // MARK: Device and settings

    private func watchSettings() async {
        for await settings in await observeSettings() {
            if settings.priceScale != priceScale { priceScale = settings.priceScale }
            if settings.tankSize != tankSize { tankSize = settings.tankSize }
            guard settings.product != product else { continue }
            product = settings.product
            pinned = nil
            observe()
            observeFavoriteStations()
        }
    }

    private func watchLocation() async {
        // CarPlay can't show the prompt; once the user allows location on the iPhone, carry on.
        while await locateUser.status() != .authorized {
            if !locationDenied { log.notice("location not allowed") }
            locationDenied = true
            try? await Task.sleep(for: locationCheckInterval)
            if Task.isCancelled { return }
        }
        locationDenied = false
        log.notice("location allowed, waiting for a fix")
        for await coordinate in await locateUser.updates() {
            if let origin, coordinate.distance(to: origin) < Self.reloadDistance { continue }
            await move(to: coordinate)
        }
    }
}
