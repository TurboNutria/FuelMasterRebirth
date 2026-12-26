#if os(iOS)
import CarPlay
import DesignTokens
import DomainLayer
import MapKit
import OSLog
import UIKit
import ViewModelLayer

/// Builds and owns the CarPlay templates (Bear note 06, "CarPlay"; design in 05 round 13).
/// The scene delegate in the app creates one per connection and drops it on disconnect.
/// It only turns `CarPlayViewModel`'s state into templates.
///
/// Cerca: the 12 nearest pins, the pin card and the fuel picker. Favoritas: the favourites cheapest
/// first; tapping one opens its card on Cerca. Alerts: location not allowed, and no prices.
@MainActor
public final class CarPlayController: NSObject {
    private let interface: CPInterfaceController
    private let viewModel: CarPlayViewModel
    private let openURL: (URL) -> Void
    private let nearby: CPPointOfInterestTemplate
    private let favorites: CPListTemplate
    private let tabs: CPTabBarTemplate
    private let pins = PinImages()
    private let format = DisplayFormat()
    private var run: Task<Void, Never>?

    /// What the map shows, so a change that doesn't touch the pins (a tap selecting one) doesn't
    /// reset the map and close the card.
    private var shownStations: [CarPlayStation] = []
    private var shownScale: PriceScale?
    private var shownProduct: Product?
    private var shownFavorites: [CarPlayStation]?
    private var shownFocus = 0
    private var shownStatus: CarPlayStatus?
    /// The alert on screen, so only ours is dismissed.
    private weak var alert: CPAlertTemplate?

    /// `openURL` opens Maps through the CarPlay scene, for "Cómo llegar".
    public init(interface: CPInterfaceController, viewModel: CarPlayViewModel, openURL: @escaping (URL) -> Void) {
        self.interface = interface
        self.viewModel = viewModel
        self.openURL = openURL

        let nearbyTitle = String(localized: "Cerca", bundle: .module)
        nearby = CPPointOfInterestTemplate(title: nearbyTitle, pointsOfInterest: [], selectedIndex: NSNotFound)
        nearby.tabTitle = nearbyTitle
        nearby.tabImage = UIImage(systemName: "fuelpump")

        let favoritesTitle = String(localized: "Favoritas", bundle: .module)
        favorites = CPListTemplate(title: favoritesTitle, sections: [])
        favorites.tabTitle = favoritesTitle
        favorites.tabImage = UIImage(systemName: "star")
        favorites.emptyViewTitleVariants = [String(localized: "Aún no tienes favoritas", bundle: .module)]
        tabs = CPTabBarTemplate(templates: [nearby, favorites])
        super.init()
        nearby.pointOfInterestDelegate = self
    }

    public func start() {
        interface.setRootTemplate(tabs, animated: false, completion: nil)
        Self.logLimits()
        run = Task { await viewModel.start() }
        track()
    }

    public func stop() {
        run?.cancel()
        run = nil
    }

    // MARK: Rendering

    /// Redraws whenever the state it reads changes.
    private func track() {
        withObservationTracking {
            render()
        } onChange: { [weak self] in
            Task { @MainActor in self?.track() }
        }
    }

    private func render() {
        let product = viewModel.product
        if product != shownProduct {
            shownProduct = product
            nearby.trailingNavigationBarButtons = [fuelButton(product)]
            favorites.trailingNavigationBarButtons = [fuelButton(product)]
        }
        renderMap()
        renderFavorites()
        renderAlert()
    }

    private func renderMap() {
        let stations = viewModel.stations
        let scale = viewModel.priceScale
        // Read so the card follows a selection the view model makes (a tapped favourite).
        let selectedID = viewModel.selectedID
        let focus = viewModel.focusRequest
        let scaleChanged = scale != shownScale
        guard stations != shownStations || scaleChanged || focus != shownFocus else { return }
        shownStations = stations
        shownScale = scale
        let points = stations.map { pointOfInterest(for: $0, priceScale: scale) }
        let selected = stations.firstIndex { $0.id == selectedID } ?? NSNotFound
        nearby.setPointsOfInterest(points, selectedIndex: selected)
        Logger.carPlay.notice("map: \(points.count) pins")
        if focus != shownFocus {
            shownFocus = focus
            tabs.select(nearby)
        }
        if scaleChanged { shownFavorites = nil }
    }

    /// Favoritas: logo, name, "street · distance", and the price chip at the end (canvas: CarPlay Favoritas).
    private func renderFavorites() {
        let stations = viewModel.favorites
        let loaded = viewModel.hasLoadedFavorites
        guard loaded, stations != shownFavorites else { return }
        shownFavorites = stations
        let scale = interface.carTraitCollection.displayScale
        let priceScale = viewModel.priceScale
        let limit = CPListTemplate.maximumItemCount
        let items = stations.prefix(limit).map { station in
            let summary = station.summary
            var detail = summary.station.address.street
            if let distance = summary.distance { detail += " · " + format.distance(meters: distance) }
            let item = CPListItem(
                text: summary.station.name, detailText: detail,
                image: pins.logo(for: summary.station.brand, displayScale: scale),
                accessoryImage: pins.image(for: summary, selected: false, displayScale: scale, priceScale: priceScale,
                                           limit: CPListItem.maximumImageSize),
                accessoryType: .none
            )
            item.handler = onMain { [weak self] completion in
                self?.viewModel.showFavorite(station.id)
                completion()
            }
            return item
        }
        favorites.updateSections(items.isEmpty ? [] : [CPListSection(items: Array(items))])
    }

    /// One alert at a time, for the status that needs one. It goes away when the status changes.
    private func renderAlert() {
        let status = viewModel.status
        guard status != shownStatus else { return }
        shownStatus = status
        if let alert, interface.presentedTemplate === alert {
            interface.dismissTemplate(animated: true, completion: nil)
        }
        let next: CPAlertTemplate? = switch status {
        case .needsLocation:
            CPAlertTemplate(titleVariants: [String(localized: "Permite la ubicación en el iPhone", bundle: .module)],
                            actions: [CPAlertAction(title: String(localized: "Aceptar", bundle: .module), style: .cancel,
                                                     handler: onMain { [weak self] in
                                self?.interface.dismissTemplate(animated: true, completion: nil)
                            })])
        case .noPrices:
            CPAlertTemplate(titleVariants: [String(localized: "No hay precios", bundle: .module)], actions: [
                CPAlertAction(title: String(localized: "Reintentar", bundle: .module), style: .default,
                              handler: onMain { [weak self] in
                    guard let self else { return }
                    interface.dismissTemplate(animated: true, completion: nil)
                    // Shown again if the retry fails too.
                    shownStatus = nil
                    Task { await self.viewModel.refresh(force: true) }
                }),
                CPAlertAction(title: String(localized: "Cerrar", bundle: .module), style: .cancel,
                              handler: onMain { [weak self] in
                    self?.interface.dismissTemplate(animated: true, completion: nil)
                }),
            ])
        case .loading, .ready:
            nil
        }
        guard let next else { return }
        alert = next
        interface.presentTemplate(next, animated: true, completion: nil)
    }

    private func pointOfInterest(for station: CarPlayStation, priceScale: PriceScale) -> CPPointOfInterest {
        let summary = station.summary
        let coordinate = CLLocationCoordinate2D(latitude: summary.station.coordinate.latitude,
                                                longitude: summary.station.coordinate.longitude)
        let item = MKMapItem(location: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude), address: nil)
        item.name = summary.station.name
        let scale = interface.carTraitCollection.displayScale
        let line = detailLine(station)
        let point = CPPointOfInterest(
            location: item, title: summary.station.name, subtitle: summary.station.address.street, summary: line,
            detailTitle: summary.station.name, detailSubtitle: summary.station.address.street, detailSummary: line,
            pinImage: pins.image(for: summary, selected: false, displayScale: scale, priceScale: priceScale,
                                 limit: CPPointOfInterest.pinImageSize),
            selectedPinImage: pins.image(for: summary, selected: true, displayScale: scale, priceScale: priceScale,
                                         limit: CPPointOfInterest.selectedPinImageSize)
        )
        point.userInfo = station.id.rawValue
        point.primaryButton = CPTextButton(title: String(localized: "Cómo llegar", bundle: .module),
                                           textStyle: .confirm, handler: onMain { [weak self] in
            self?.directions(to: coordinate)
        })
        let favoriteTitle = summary.isFavorite
            ? String(localized: "Quitar de favoritos", bundle: .module)
            : String(localized: "Añadir a favoritos", bundle: .module)
        point.secondaryButton = CPTextButton(title: favoriteTitle, textStyle: .normal, handler: onMain { [weak self] in
            guard let self else { return }
            Task { await self.viewModel.toggleFavorite(station.id) }
        })
        return point
    }

    /// "1,859 € · 850 m · 24 h".
    private func detailLine(_ station: CarPlayStation) -> String {
        var parts = [format.priceWithCurrency(station.summary.price.amount)]
        if let distance = station.summary.distance { parts.append(format.distance(meters: distance)) }
        parts.append(station.hours.carPlayText)
        return parts.joined(separator: " · ")
    }

    // MARK: Actions

    private func directions(to coordinate: CLLocationCoordinate2D) {
        var components = URLComponents()
        components.scheme = "maps"
        components.queryItems = [URLQueryItem(name: "daddr", value: "\(coordinate.latitude),\(coordinate.longitude)"),
                                 URLQueryItem(name: "dirflg", value: "d")]
        guard let url = components.url else { return }
        openURL(url)
    }

    private func fuelButton(_ product: Product) -> CPBarButton {
        CPBarButton(title: String(localized: product.displayName), handler: onMain { [weak self] in
            self?.showFuels()
        })
    }

    /// The fuels sold around the car, the chosen one ticked. Choosing one changes the shared setting.
    private func showFuels() {
        let current = viewModel.product
        let items = viewModel.offeredProducts.map { product in
            let item = CPListItem(text: String(localized: product.displayName), detailText: nil, image: nil,
                                  accessoryImage: product == current ? UIImage(systemName: "checkmark") : nil,
                                  accessoryType: .none)
            item.handler = onMain { [weak self] completion in
                guard let self else { return completion() }
                Task {
                    await self.viewModel.select(product)
                    completion()
                    self.interface.popTemplate(animated: true, completion: nil)
                }
            }
            return item
        }
        let list = CPListTemplate(title: String(localized: "Combustible", bundle: .module),
                                  sections: [CPListSection(items: items)])
        interface.pushTemplate(list, animated: true, completion: nil)
    }

    /// The car's limits, which can differ per vehicle; the map takes at most 12 pins (CarPlay header).
    private static func logLimits() {
        let pin = CPPointOfInterest.pinImageSize
        let selected = CPPointOfInterest.selectedPinImageSize
        Logger.carPlay.notice("""
            limits: tabs \(CPTabBarTemplate.maximumTabCount), list items \(CPListTemplate.maximumItemCount), \
            sections \(CPListTemplate.maximumSectionCount), \
            list image \(Int(CPListItem.maximumImageSize.width))×\(Int(CPListItem.maximumImageSize.height)), pin \(Int(pin.width))×\(Int(pin.height)), \
            selected pin \(Int(selected.width))×\(Int(selected.height))
            """)
    }
}

extension CarPlayController: CPPointOfInterestTemplateDelegate {
    /// Panning doesn't load more stations in v1: the map stays on the 12 nearest the car.
    public nonisolated func pointOfInterestTemplate(_ pointOfInterestTemplate: CPPointOfInterestTemplate,
                                                    didChangeMapRegion region: MKCoordinateRegion) {}

    public nonisolated func pointOfInterestTemplate(_ pointOfInterestTemplate: CPPointOfInterestTemplate,
                                                    didSelectPointOfInterest pointOfInterest: CPPointOfInterest) {
        // Called on CarPlay's XPC queue, not the main one (crashed in a real car, 2026-12-24).
        let id = (pointOfInterest.userInfo as? String).map { StationID($0) }
        Task { @MainActor in self.viewModel.select(id) }
    }
}

/// CarPlay can call handlers off the main queue (see the delegate above). A closure written in
/// this main-actor class would trap there, so every handler goes through these and hops over.
private func onMain<Sender>(_ body: @escaping @MainActor @Sendable () -> Void) -> @Sendable (Sender) -> Void {
    { _ in Task { @MainActor in body() } }
}

/// A list row's handler; `completion` stops the row's spinner and runs on the main actor.
private func onMain(
    _ body: @escaping @MainActor @Sendable (_ completion: @escaping @MainActor () -> Void) -> Void
) -> @Sendable (any CPSelectableListItem, @escaping () -> Void) -> Void {
    { _, completion in
        nonisolated(unsafe) let completion = completion
        Task { @MainActor in body { completion() } }
    }
}

extension HoursSummary {
    /// "24 h", "7:30–22:00", "Cerrada hoy".
    var carPlayText: String {
        switch today {
        case .allDay: String(localized: "24 h", bundle: .module, comment: "Open all day, short")
        case .ranges(let ranges): ranges
        case .closedAllDay: String(localized: "Cerrada hoy", bundle: .module)
        case .unknown(let raw): raw
        }
    }
}

extension Logger {
    static let carPlay = Logger(subsystem: "com.turbonutria.FuelMaster", category: "carplay")
}
#endif
