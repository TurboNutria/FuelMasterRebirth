# FuelMaster

Find the cheapest fuel near you in Spain, using the official prices published by the Spanish Ministry for the Ecological Transition (MITECO).

FuelMaster 2.0 is a from-scratch rewrite of the original FuelMaster (UIKit, 2021–2022). It has a new architecture, a new design and a new way of fetching data. The old app downloaded the ministry's 12 MB national file on every launch. This version asks for one province at a time and keeps a local cache, so it opens quickly and still works offline.

Built in SwiftUI for iPhone, iPhone Duo, iPad, Apple Watch and widgets. Spanish first, with English (UK).

<p align="center">
  <img src="docs/screenshots/duo-open-list-map.png" width="720" alt="FuelMaster on an open iPhone Duo: station list on the left, price map on the right">
</p>

## iPhone Duo

The iPhone Duo was a requirement from day one, not a port. The layout follows the device's state as you fold and unfold it, and your selection and any open station carry over between states.

### Closed

On the outer screen the app works like it does on any iPhone: one screen at a time, with the tab bar along the side of the map.

<p align="center">
  <img src="docs/screenshots/duo-closed-map.png" width="150" alt="Map on the closed Duo">
  <img src="docs/screenshots/duo-closed-stations.png" width="150" alt="Station list on the closed Duo">
  <img src="docs/screenshots/duo-closed-detail.png" width="150" alt="Station detail on the closed Duo">
  <img src="docs/screenshots/duo-closed-favourites.png" width="150" alt="Favourites on the closed Duo">
  <img src="docs/screenshots/duo-closed-search.png" width="150" alt="Search on the closed Duo">
</p>

### Open

Unfolded, the screen splits along the fold: the panel (Stations, Favourites, Search, Settings) on one half and the map on the other. A station opens as a pane over the map's half, so the list stays where it was. The panel can be collapsed to give the map the whole screen.

<p align="center">
  <img src="docs/screenshots/duo-open-list-map.png" width="400" alt="Open Duo: list and map side by side">
  <img src="docs/screenshots/duo-open-list-detail.png" width="400" alt="Open Duo: list with a station's detail beside it">
</p>

- **Turned a quarter** (fold running across): the map goes on top and the panel below.
- **Closed and held sideways**: the outer screen becomes a forecourt-style price board with seven-segment digits (`ViewLayer/Tent`).

The fold's position comes from the regions the system reserves in the view's geometry (`FoldReader`, `FoldLine`, iOS 27.1+), not from the device model. Bending or flattening the phone keeps the same layout.

## iPhone

A tab bar with Map, Stations, Favourites, Settings and Search. In landscape, the list and the map sit side by side.

<p align="center">
  <img src="docs/screenshots/iphone-map.png" width="150" alt="Price map on iPhone">
  <img src="docs/screenshots/iphone-stations.png" width="150" alt="Station list on iPhone">
  <img src="docs/screenshots/iphone-detail.png" width="150" alt="Station detail on iPhone">
  <img src="docs/screenshots/iphone-favourites.png" width="150" alt="Favourites on iPhone">
  <img src="docs/screenshots/iphone-search.png" width="150" alt="Search on iPhone">
</p>

## iPad

The map is always on screen. The panel floats over it on the left and a station's detail opens as an inspector on the right. In narrower windows the iPad switches to the same layouts as the Duo.

<p align="center">
  <img src="docs/screenshots/ipad-map.png" width="400" alt="iPad: station list over the map">
  <img src="docs/screenshots/ipad-detail.png" width="400" alt="iPad: list, map and a station's detail in the inspector">
</p>
<p align="center">
  <img src="docs/screenshots/ipad-favourites.png" width="400" alt="iPad: favourites over the map">
  <img src="docs/screenshots/ipad-search.png" width="400" alt="iPad: search over the map">
</p>

## Features

- **Price map.** Every station shows its price and brand logo, coloured green, yellow or red against the local average. Pins only group into a count where they would overlap.
- **Station list.** Sort by cheapest or nearest, and filter by price level.
- **Station detail.** The price compared with the average, the cost of a full tank, a 7-day chart against the province average, other fuels, opening hours, directions, share, and show on map.
- **Favourites.** The cheapest one today and each station's change since yesterday. They can be reordered.
- **Search** by brand, town or postcode.
- **Widgets** for the Home Screen (small, medium) and Lock Screen (circular, rectangular, inline). Prices refresh in the background.
- **Apple Watch.** The cheapest stations nearby and your favourites. The watch downloads prices itself, and the iPhone syncs favourites and settings over WatchConnectivity.
- **Fuels:** diesel, premium diesel, petrol 95 and 98 (E5 and E10), LPG, CNG, LNG, renewable diesel and AdBlue.
- **Your way:** accent colour, light or dark mode, three price colour scales (including ones designed for colour blindness), and a default province if you'd rather not share your location.
- **Accessibility:** VoiceOver labels, actions and rotor, large text sizes, Reduce Transparency and Reduce Motion, Increase Contrast, and Differentiate Without Colour. UI tests run Xcode's accessibility audit on every screen.
- Works offline with the last prices downloaded. No accounts, no ads and no tracking, and your location never leaves the device.

## Requirements

- Xcode 27.1 or later
- iOS / iPadOS 26.0+, watchOS 26.0+
- The package also builds for macOS 26 so the non-UI layers can be tested with `swift test`

## Building

Open `FuelMasterRebirth.xcodeproj` and run one of these schemes:

| Scheme | Target |
|---|---|
| `FuelMasterRebirth` | iPhone, iPad and iPhone Duo app, the widget extension and the UI tests |
| `FuelMasterWatch` | Apple Watch app |

From the command line:

```bash
xcodebuild -scheme FuelMasterRebirth -destination 'platform=iOS Simulator,name=iPhone 17' build
```

The App Group that shares the price cache with the widgets is only set for simulator builds (`CODE_SIGN_ENTITLEMENTS[sdk=iphonesimulator*]`). On a device signed with a free account, the widgets show "Sin precios".

## Tests

Unit tests for the Network, Data, Domain and ViewModel layers live in the Swift package and run on macOS. The package also draws the shaded page on the Mac's GPU and checks that every text colour keeps a contrast of 4.5:1 on it:

```bash
cd Packages/FuelMasterKit && swift test
```

The accessibility audits are UI tests in `UITests/` and need a simulator:

```bash
xcodebuild test -scheme FuelMasterRebirth -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Architecture

The app targets are thin. Almost all of the code lives in the local Swift package `Packages/FuelMasterKit`, split into layers:

```
View → ViewModel → Domain ← Data → Network
```

| Target | What it holds |
|---|---|
| `NetworkLayer` | HTTP client and connectivity monitor |
| `DataLayer` | Ministry DTOs and mapping, the SwiftData cache, repositories, and iPhone ↔ Watch sync (`Companion/`) |
| `DomainLayer` | Models, repository protocols and use cases |
| `ViewModelLayer` | `@Observable` view models, the router and layout mode, and formatters |
| `DesignTokens` | Colours, brand logos, the price chip and the other pieces every UI target shares |
| `ViewLayer` | The iPhone, iPad and Duo screens, layouts, and the price board |
| `WidgetViewLayer` | Widget views, without linking the app's screens |
| `WatchViewLayer` | Watch screens |

`RootView` picks one of three layout modes from the size classes and window size:

- `tabs`: portrait iPhone, closed Duo, narrow iPad window
- `sideBySide`: iPhone in landscape
- `split`: iPad, open Duo

View models are created once in `App/AppDependencies.swift`, so switching layouts never resets them.

### Data source

Prices come from the ministry's REST service at `energia.serviciosmin.gob.es`, with `sedeaplicaciones.minetur.gob.es` as a fallback. The repository first tries whichever host answered last. Requests use the per-province endpoints, and results go into a SwiftData cache behind the `StationRepository` protocol. A backend can later replace the ministry calls behind that same protocol. `Tools/generate_geography.py` builds the bundled province and town catalogues from the ministry's own data, with no third-party map data.

## Debug launch arguments

DEBUG builds read these arguments, which are useful for screenshots and UI tests. Each one takes a value.

| Argument | Effect |
|---|---|
| `-FMSkipOnboarding YES` | Skip onboarding |
| `-FMResetOnboarding YES` | Show onboarding again |
| `-FMInitialTab map\|list\|favorites\|settings\|search` | Open on a tab |
| `-FMSelectStation 3213` | Open a station's detail |
| `-FMSeedFavorites 3213,2909` | Add favourites, in that order |
| `-FMSearch repsol` | Start with a search |
| `-FMWidgetGallery YES` | Show every widget inside the app |
| `-FMFlatPage YES` | Draw pages flat, as with Reduce Transparency |
| `-FMFakeFold YES` | Simulate the open Duo's fold on an iPad simulator |
| `-FMFakeFoldAcross YES` | With `-FMFakeFold`, turn the fold horizontal |

The Watch app has its own: `-FMWatchPage favorites`, `-FMWatchStation <id>`, `-FMWatchFuelPicker YES` and `-FMWatchFavorite <id>`.

## App Store

Listing text (es-ES, en-GB) is in `appstore/metadata/` and the screenshots are in `appstore/screenshots/`. The README images in `docs/screenshots/` are reduced copies of these.

## Data and trademarks

Fuel prices are open data published by the Ministerio para la Transición Ecológica y el Reto Demográfico. Fuel brand names and logos belong to their owners.
