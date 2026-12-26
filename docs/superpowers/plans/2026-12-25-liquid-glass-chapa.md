# Liquid Glass on Chapa Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every page sits on Chapa, the cheapest price is a lit sign, the controls people need while scrolling are glass that stays on screen, and the panel beside the map becomes glass over it.

**Architecture:** The trial on this branch (the Chapa shader and how it follows touches) is kept. Around it, `ViewLayer` gains a few small pieces: the sign, the top bar, the plate and the panel's coat. What a sign holds is worked out in `DomainLayer` and `ViewModelLayer`, where it's unit-tested, and the page's contrast is tested by running the app's own shader on the Mac's GPU.

**Tech Stack:** Swift 6.2, SwiftUI with Metal shaders, MapKit through UIKit, Swift Testing, XCTest UI tests with Xcode's accessibility audit.

**Spec:** [2026-12-25-liquid-glass-chapa-design.md](../specs/2026-12-25-liquid-glass-chapa-design.md), with [liquid-glass-wireframes.html](../../design/liquid-glass-wireframes.html) for the look. Read both first. Where a number differs, this plan wins, then the design.

The tasks follow the design's order: page (1), signs (2–6), glass (7–8), plates (9), glass panel (10–11), final check (12). Each one leaves the app complete, so the work can stop after any of them. The colours, shader code and layouts given here were tried on simulators or in a scratch copy; "measure" marks what wasn't.

## Global Constraints

- iOS and iPadOS 26.0, Swift 6 language mode, no new dependencies.
- `swift test` builds `ViewLayer` for macOS: iOS-only API goes inside `#if os(iOS)` or `#if canImport(UIKit)`.
- All text keeps 4.5:1 in light and dark, with a finger or a ring under it, on the page, plates, signs and glass. Icons keep 3:1.
- On a sign only the `ColorTokens.sign…` colours, never the accent. One sign per page.
- Glass only on controls that float over something that moves, and on a page's one main button. Never on content, never on other glass, nothing inside a panel.
- With no touch and no scrolling, nothing is redrawn. Flat with Reduce Transparency or Increase Contrast; still with Reduce Motion or in Low Power Mode.
- Widgets, Watch app, tab bar, small map pins, heat map, the Duo's sideways price board and the icon keep their look. Views they share (`GapLine`, `ChangeLabel`, `BoardPrice`, `PriceChip`) change only through new parameters or environment values that default to today's look.
- New texts are Spanish in the code, with `en-GB` in that target's `Resources/Localizable.xcstrings`.
- Repo style: 4 spaces, no file header, and `///` comments in plain English that say why.
- Work on `feature/liquid-glass-shading`. One commit per task, ending with the session's attribution line. Don't push.
- Never put the open Duo in a `NavigationSplitView`, or tie that view's column to a measured width: the first crashed, the second laid itself out forever.
- Titles sit at one height in every tab, with the system's navigation bars hidden. Station pages keep the system's bars, and the pages inside Ajustes open through its path. The Duo and the iPad depend on that.

## Review Focus

What's most likely to bite someone using the app, and the test that pins it:

1. Switching to "Más barata" while the rows are still in the old order: the sign never calls the nearest station the cheapest (Task 2).
2. Removing or reordering favourites changes which is the cheapest, or who wins a tie: the sign moves at once (Task 6).
3. A tap between the top bar's two pieces of glass, over a row that has faded out: nothing opens (Task 7).
4. Long names and streets at the largest text size, on a sign: they wrap and nothing is cut (Tasks 5 and 6).
5. Hiding and showing the panel: the map's visible part and VoiceOver follow, the list stays where it was (Tasks 10 and 11).

## Commands

```bash
cd Packages/FuelMasterKit && swift test          # about 30 s; --filter SuiteName for one suite

# UI tests, from the repo root
xcodebuild test -scheme FuelMasterRebirth -derivedDataPath /tmp/fm-iphone \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' -only-testing:FuelMasterUITests/SUITE/TEST
xcodebuild test -scheme FuelMasterRebirth -derivedDataPath /tmp/fm-ipad \
  -destination 'platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=26.5' -only-testing:FuelMasterUITests/SUITE/TEST

# Both simulators need a place, once
xcrun simctl location UDID set 40.4169,-3.7035
xcrun simctl privacy UDID grant location com.turbonutria.FuelMaster
```

"iPhone: `Suite/test`" and "iPad: `Suite/test`" below mean these. The two don't depend on each other, so run them at the same time. "Look" means launching the app on the simulator, in light and dark.

## Files

Paths are under `Packages/FuelMasterKit/`. New ones:

| File | Holds | Task |
|---|---|---|
| `Sources/ViewLayer/DesignSystem/Backdrop/Chapa.swift` | The call to the page's shader, its warm-up, when pages are shaded | 1 |
| `Sources/ViewModelLayer/Stations/CheapestSign.swift` | What the list's sign holds and what's left for the board | 2 |
| `Sources/ViewLayer/DesignSystem/Sign/SignPanel.swift`, `SignPrice.swift` | The dark panel; the lit digits with what goes beside them | 3 |
| `Sources/ViewLayer/DesignSystem/Components/FuelTag.swift`, `StationSpeech.swift` | A fuel's pump label; what VoiceOver says for a price or a station | 3 |
| `Sources/ViewLayer/Detail/StationSign.swift` | The station page's sign | 3 |
| `Sources/ViewLayer/Stations/CheapestSignView.swift` | The list's sign | 5 |
| `Sources/ViewLayer/Favorites/FavoriteSign.swift` | Favoritos' sign | 6 |
| `Sources/ViewLayer/DesignSystem/TopBar.swift` | The bar that stays, and how rows fade out under it | 7 |
| `Sources/ViewLayer/Map/MapButtons.swift` | Location and layers on one piece of glass | 8 |
| `Sources/ViewLayer/DesignSystem/Plate.swift` | The see-through plate | 9 |
| `Sources/ViewLayer/DesignSystem/Backdrop/PanelCoat.swift` | The coat over a panel's glass, which lights up under a finger | 10 |
| `Sources/ViewLayer/Layout/PanelGlass.swift` | Our own floating glass panel | 11 |

Tests: `Tests/ViewLayerTests/` (new target, Task 1), `Tests/ViewModelLayerTests/CheapestSignTests.swift`, and in the repo's `UITests/` `StationTouchTests.swift` (Task 4) and `PanelTests.swift` (Task 10). That folder is synchronized with Xcode, so new files join by themselves.

---

### Task 1: Chapa alone, with a contrast test

**Files:**
- Create: `Chapa.swift`, `Tests/ViewLayerTests/PageProbe.swift`, `PageContrastTests.swift`, `TouchMotionTests.swift`
- Delete: `BackdropStyle.swift`, `BackdropLand.swift` (in `DesignSystem/Backdrop/`)
- Modify: `Backdrop.metal:1-105,157-235`, `ScreenBackdrop.swift:18-81`, `Settings/AppearanceScreen.swift:34-36,42-62`, `Layout/RootView.swift:86`, `DesignTokens/ColorTokens.swift:77-82,172-174`, `Package.swift`; in the repo `Config/Info.plist`, `App/Assets.xcassets/LaunchBackground.colorset/Contents.json`, `UITests/AccessibilityAuditTests.swift:44`, `README.md`

**Interfaces:**
- Produces: `enum Chapa { static func shader(page: CGRect, scroll: CGFloat, isDark: Bool, sign: CGRect?, touch: TouchMotion.Pose) -> Shader; static func prepare() async; static var isFlat: Bool }`; `EnvironmentValues.isShaded: Bool`; for tests `PageProbe.shared.luminance(in: ColorScheme, plate: Color?) throws -> ClosedRange<Double>`, `Color.luminance(in: ColorScheme) -> Double`, `contrast(_: Double, _: Double) -> Double`.

- [ ] **Step 1: Write the contrast test**

Add `.testTarget(name: "ViewLayerTests", dependencies: ["ViewLayer", "DesignTokens", "ViewModelLayer", "DomainLayer"])` to `Package.swift`, and in `PageContrastTests.swift`:

```swift
@Suite("Contrast on the shaded page") @MainActor
struct PageContrastTests {
    @Test(arguments: [ColorScheme.light, .dark])
    func everythingWrittenOnThePageReads(scheme: ColorScheme) throws {
        let page = try PageProbe.shared.luminance(in: scheme, plate: nil)
        for (name, ink) in Ink.onPage {
            let light = ink.luminance(in: scheme)
            let ratio = min(contrast(light, page.lowerBound), contrast(light, page.upperBound))
            #expect(ratio >= 4.5, "\(name) \(ratio)")
        }
    }
}

func contrast(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }
```

- `Ink.onPage: [(String, Color)]`: `textPrimary`, `textSecondary`, `closed`, `priceDown`, `priceUp`; the tint of every `AccentPreset` and of the custom accents `0xFFE066`, `0x1A2A5A`, `0x808080`, `0x00FFFF` and `0xFF0000`; and each `PriceScale` and level's digits (`pin.rim == nil ? pin.background : pin.foreground`).
- `Color.luminance(in:)`: `resolve(in:)` with that `colorScheme`, then 0.2126, 0.7152 and 0.0722 of the linear channels.
- Keep the suite, the probe and these helpers on `@MainActor`. Resolving SwiftUI colours elsewhere while tests run in parallel hangs the whole run.

- [ ] **Step 2: Write the probe it uses**

`@MainActor final class PageProbe` reads `Backdrop.metal` through `#filePath`, strips `[[stitchable]] `, appends this kernel and builds both with `makeLibrary(source:)`. It compares on the GPU because reading 760 pages back takes a debug build minutes.

```metal
struct Input { float4 bounds, sign, finger, plate; float2 wake; float scroll, dark; int rings; int3 unused; };
kernel void probe(uint2 id [[thread_position_in_grid]], constant Input &in [[buffer(0)]],
                  device const float *rings [[buffer(1)]], device atomic_uint *range [[buffer(2)]]) {
    float3 page = float3(bodywork(float2(id) + 0.5, in.bounds, in.scroll, in.dark, in.sign, in.finger.xyz, in.wake, rings, in.rings).rgb);
    // As the screen shows it, in 8 bits, with the plate over it.
    float3 seen = rint(mix(saturate(page), in.plate.rgb, in.plate.a) * 255) / 255;
    uint light = uint(luminance(linearized(seen)) * 1e8);
    atomic_fetch_min_explicit(&range[0], light, memory_order_relaxed);
    atomic_fetch_max_explicit(&range[1], light, memory_order_relaxed);
}
```

One command buffer, one `dispatchThreads` over the whole page for each case (16 × 16 groups), one 8-byte shared buffer that starts at `[UInt32.max, 0]`. The cases:

- Pages: 402 × 874 with a sign (centre 201, 262, half size 181 × 90); 402 × 874 scrolled 600, no sign; 1032 × 1376 with a sign (centre 516, 262, half size 496 × 90); 420 × 1376, no sign.
- 95 touches on each. None; then at x 8, 50 and 92 % by y 3 to 97 % in steps of 18.8 %: held (press 1), springing back (press −0.31 and a ring aged 0.22 there) and dragged (press 1.1, wake 260 pt below). Then 40 seeded random ones: press −0.35 to 1.05, wake up to 150 pt across and 250 pt along, and four rings of strength 1 aged 0.05 + 0.12·i + 0 to 0.3. In half of these touches the rings start right at the finger, in the rest up to 80 pt from it.

- [ ] **Step 3: Run it**

`swift test --filter PageContrastTests`. Expected: FAIL. In light, `custom 808080` at 4.31. In dark, most inks, because on macOS the tokens have no dark side yet.

- [ ] **Step 4: Fix the colours in `ColorTokens.swift`**

- Lines 172–174, macOS: `self.init(nsColor: NSColor(name: nil) { appearance in … })`, dark when `appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua`, each side with its own opacity.
- Lines 77–82: `customTint` measures against light `0xECECEC` and dark `0x343434`, Chapa's two limits. Say so in its comment.

- [ ] **Step 5: Run it again**

Expected: PASS in under a second. The lowest are 4.50 in light (the green accent) and 4.57 in dark (`custom 808080`).

- [ ] **Step 6: Pin the touch motion**

`TouchMotionTests.swift`, with `place = CGPoint(x: 100, y: 200)`. These pass at once: they cover what the trial built.

```swift
@Test func nothingMovesUntilItsTouched()                        // press 0, no rings at any time
@Test func aHeldFingerPressesThePageAndADragLeavesAGroove() {
    var motion = TouchMotion()
    motion.began(at: place, time: 0)
    #expect(abs(motion.pose(at: 1).press - 1) < 0.02)
    motion.moved(to: CGPoint(x: 100, y: 500), time: 1)
    #expect(motion.pose(at: 1.1).finger.y > 450)                // the light keeps up with the finger…
    #expect(motion.pose(at: 1.1).wake.y < 350)                  // …and the groove's end is still on its way
}
@Test func liftingSpringsBackSendsOneRingAndSettles() {
    var motion = TouchMotion()
    motion.began(at: place, time: 0)
    motion.ended(at: place, time: 0.5)
    #expect(motion.pose(at: 0.6).rings.count == 1)
    #expect((0..<90).map { motion.pose(at: 0.5 + Double($0) / 60).press }.min()! < -0.1)
    let settled = motion.pose(at: 0.5 + TouchMotion.settling)
    #expect(settled.rings.isEmpty && abs(settled.press) < 0.01)
}
@Test func aFingerThatNeverLandedDoesNothing()                  // moved and ended without began: press 0, no rings
```

- [ ] **Step 7: Leave only Chapa**

- `Chapa.swift`: the `bodywork` call from `BackdropStyle.shader` without `land`; `prepare()` compiles that one shader; `isFlat` is `-FMFlatPage YES` in DEBUG builds and false in release. `isShaded` is false with Reduce Transparency, Increase Contrast or `isFlat`.
- `ScreenBackdrop.swift`: drop `style`, `land` and the station list; draw `Backdrop` when `isShaded`.
- `Backdrop.metal`: delete `film`, `terrain` and `relief`, and `Surface.height` with the two lines that fill it, which only they read. Its comment describes one page.
- Delete `BackdropTrial` and its use. `RootView` calls `Chapa.prepare()`.

- [ ] **Step 8: 120 Hz, launch colour, audits, README**

- `Config/Info.plist`: `<key>CADisableMinimumFrameDurationOnPhone</key><true/>`.
- `LaunchBackground`: light `F0F1EF`, dark `17181B`, the page's average, so opening the app doesn't flash.
- `AccessibilityAuditTests.swift:44`: every audit also passes `-FMFlatPage YES`. Comment: Xcode reports false contrast failures on shaded pages, and `PageContrastTests` covers those.
- README: a row in the arguments table (`-FMFlatPage YES` · Draw pages flat, as with Reduce Transparency), and "Tests" says the package also tests the shaded page's contrast.

- [ ] **Step 9: Check and commit**

`swift test`: all pass. iPhone: `AccessibilityAuditTests/testStations`, `testDetail`, `testSettings`: PASS. Look: the page is as before, it lights up under a finger, Apariencia has no "Fondo (prueba)".

```bash
git add -A && git commit -m "Keep Chapa as the only page background and test its contrast"
```

---

### Task 2: What the list's sign holds

**Files:**
- Create: `Sources/ViewModelLayer/Stations/CheapestSign.swift`
- Modify: `DomainLayer/UseCases/ObserveNearbyStations.swift:36-54,147`, `ViewModelLayer/Stations/StationListViewModel.swift:35-46,230-244`, `Tests/ViewModelLayerTests/Fakes.swift:10-22`
- Test: `Tests/ViewModelLayerTests/CheapestSignTests.swift`, `Tests/DomainLayerTests/UseCaseTests.swift` (`NearbyTests`)

**Interfaces:**
- Produces: `NearbyResult.provinceAverages: [ProvinceID: Decimal]` (init default `[:]`); `StationListRow.belowAverage: Decimal?` and `.provinceLevel: PriceLevel?`; `StationListContent.sort: StationSort`, `.filter: LevelFilter` and `.sign: CheapestSign?`; `StationListContent.bands(under: CheapestSign?, opened: Decimal?) -> [PriceBand<StationListRow>]`; and

```swift
public struct CheapestSign: Sendable, Equatable {
    public let price: Price
    public let stations: [StationListRow]   // everyone at that price up to five; with more, the first four
    public let more: [StationListRow]       // the rest, behind "N más"
    public let belowAverage: Decimal?       // both nil when the tied stations are in different provinces
    public let level: PriceLevel?
}
```

- [ ] **Step 1: Write the failing tests**

In `NearbyTests`:

```swift
/// Near a border the list mixes two provinces; its sign still has to agree with the station's page.
@Test func eachProvinceKeepsItsOwnAverageAsTheStationsPageShowsIt() async throws {
    let madrid = ProvinceID("28"), toledo = ProvinceID("45")
    let cache = FakeCache(stored: [madrid: [Fixtures.station("M1", diesel: "1.800"), Fixtures.station("M2", diesel: "1.900")],
                                   toledo: [Fixtures.station("T1", diesel: "1.500", province: "45"),
                                            Fixtures.station("T2", diesel: "1.600", province: "45")]])
    let result = try await ObserveNearbyStations(cache: cache, favorites: FakeFavorites())
        .load(NearbyRequest(provinces: [madrid, toledo], area: .radius(center: sol, meters: 3000), product: .diesel))
    #expect(result.provinceAverages == [madrid: Decimal(string: "1.85")!, toledo: Decimal(string: "1.55")!])
    #expect(result.summary?.average == Decimal(string: "1.7"))
    let page = try await GetStationDetail(cache: cache, favorites: FakeFavorites())
        .load(StationDetailRequest(stationID: StationID("T1"), product: .diesel, tankSize: 55))
    #expect(page?.areaAverage == result.provinceAverages[toledo])
}
```

`Fixtures.station` in `Fakes.swift` gains a last parameter, `province: String = "28"`. `CheapestSignTests.swift` uses `@testable import ViewModelLayer`, a `row(_ id:, _ price:, province: = "28", average: = "1.900", status: = .alwaysOpen) -> StationListRow` and a `content(_ rows:, sort: = .cheapest, filter: = .all) -> StationListContent`:

```swift
@Test func theCheapestHoldsItWithItsProvincesGap() throws {
    let sign = try #require(content([row("1", "1.439"), row("2", "1.459")]).sign)
    #expect(sign.stations.map(\.id.rawValue) == ["1"])
    #expect(sign.belowAverage == Decimal(string: "0.461"))
    #expect(sign.level == .cheap)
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
    #expect(border.belowAverage == nil && border.level == nil)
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
    harness.viewModel.sort = .cheapest
    #expect(harness.viewModel.state.content?.sign == nil)
    await harness.waitUntil { $0.state.content?.sign != nil }
    #expect(harness.viewModel.state.content?.sign?.stations.first?.id == StationID("cheap"))
    task.cancel()
}
```

- [ ] **Step 2: Run them**

`swift test --filter "CheapestSignTests|NearbyTests"`. Expected: doesn't compile, with no `provinceAverages`, `sign` or `sort`.

- [ ] **Step 3: Implement**

- `NearbyResult.provinceAverages`: `SummarizeArea` over each province's stations in `build`, the same way `GetStationDetail` does it.
- `StationListRow` stores `provinceAverage: Decimal?` (internal). `belowAverage` is that average minus the price, `provinceLevel` is `ClassifyPrice` against it.
- `StationListContent` stores the `sort` and `filter` its rows were loaded with, set in `apply(_:for:)`. The screen's own choice changes before the rows do, which is why `sign` and the views read these.
- `sign` exists only with `.cheapest` and `.all` or `.cheap`. The opened rest is a band of its own at the sign's price, before the others.

- [ ] **Step 4: Run them, then everything**

`swift test`. Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "Work out what the list's cheapest sign holds"
```

---

### Task 3: The lit sign, first on the station page

**Files:**
- Create: `DesignSystem/Sign/SignPanel.swift`, `SignPrice.swift`, `DesignSystem/Components/FuelTag.swift`, `StationSpeech.swift`, `Detail/StationSign.swift`
- Delete: `Detail/PriceCard.swift`, `Detail/OtherPricesCard.swift`
- Modify: `DesignTokens/ColorTokens.swift:32-43`, `Look.swift:7-11`, `GapLine.swift`, `ChangeLabel.swift`, `Metrics.swift`; `ViewLayer/DesignSystem/Components/HoursLabel.swift:24`, `StationRow.swift:218-226` (`RowSeparator`), `Detail/DetailBody.swift:16-33`, `Detail/TankCostRow.swift`
- Test: `Tests/ViewLayerTests/SignTests.swift`

**Interfaces:**
- Produces, in `DesignTokens`: `EnvironmentValues.isOnSign: Bool` (public, false by default); `GapLine.text(_ belowAverage: Decimal, format: DisplayFormat) -> String` (public static); `ColorTokens.signRed`, `ColorTokens.signSeparator`; `Metrics.signMargin: CGFloat = 16`.
- Produces, in `ViewLayer`: `View.signPadding()`, `View.signPanel()`; `SignPrice(_ price: Price, level: PriceLevel?, size: CGFloat, @ViewBuilder beside: () -> some View)`; `FuelTag.look(for: Product) -> (color: Color, label: Color, outlined: Bool)`; `StationSpeech.price(_ price: Price, level: PriceLevel?, belowAverage: Decimal?, format: DisplayFormat) -> String`; `StationSign(detail: StationDetail, product: Product)`.

- [ ] **Step 1: Write the failing tests**

```swift
@Suite("Lit signs") @MainActor
struct SignTests {
    @Test(arguments: [ColorScheme.light, .dark])
    func everythingWrittenOnASignReads(scheme: ColorScheme) {
        for ink in [ColorTokens.signText, ColorTokens.signSecondary, ColorTokens.signAmber, ColorTokens.signGreen, ColorTokens.signRed] {
            #expect(contrast(ink.luminance(in: scheme), ColorTokens.sign.luminance(in: scheme)) >= 4.5)
        }
    }

    @Test(arguments: Product.allCases, [ColorScheme.light, .dark])
    func fuelTagsRead(product: Product, scheme: ColorScheme) {
        let look = FuelTag.look(for: product), color = look.color.luminance(in: scheme)
        let other = look.outlined ? ColorTokens.sign : look.label
        #expect(contrast(color, other.luminance(in: scheme)) >= 4.5)
    }

    @Test func aPriceIsSpokenWithItsLevelThenItsGap() {
        let format = DisplayFormat(locale: Locale(identifier: "es_ES")), gap = Decimal(string: "0.065")!
        let price = Price(amount: Decimal(string: "1.439")!, product: .diesel)
        let spoken = StationSpeech.price(price, level: .cheap, belowAverage: gap, format: format)
        #expect(inOrder(["1,439", PriceLevel.cheap.spokenName, GapLine.text(gap, format: format)], in: spoken))
        #expect(!StationSpeech.price(price, level: nil, belowAverage: nil, format: format).contains(PriceLevel.cheap.spokenName))
    }
}
```

`inOrder(_ parts: [String], in text: String) -> Bool`: each part found after the one before.

- [ ] **Step 2: Run them**

`swift test --filter SignTests`. Expected: doesn't compile. Once `FuelTag.look(for:)` exists with today's colours, `fuelTagsRead` still fails at 3.4 for `petrol95E5`, `lpg` and `adBlue`.

- [ ] **Step 3: Colours that know they're on a sign**

- `signRed` `0xFF7B70`, `signSeparator` `0xFFF5E1` at 16 %.
- With `isOnSign`: `GapLine` and `ChangeLabel` use `signGreen`, `signRed` and `signSecondary`; `HoursLabel` uses `signText` when closed and `signSecondary` otherwise; `RowSeparator` uses `signSeparator`.
- `FuelTag` moves to its own file: filled green `0x27853E` and filled blue `0x3477BC` (white on them is 4.66:1); outlined tags keep `0x2E9E4A` and `0x3E8EE0`; corners 7.

- [ ] **Step 4: The sign's parts**

- `signPadding()`: 18 above and below, 20 at the sides.
- `signPanel()`: full width, `ColorTokens.sign`, corners 30, a 0.75 pt rim of white at 10 % that takes no touches, `isOnSign`, `litSign()`.
- `SignPrice`: `BoardPrice` in `signAmber` with a glow (`.shadow(color: Color(hex: 0xFFAA32).opacity(0.45), radius: 13)`), and "€/kg" after it in `signSecondary` for kilograms only. At standard sizes a `ViewThatFits(in: .horizontal)` first tries `beside` at the trailing edge on the digits' baseline, then under digits that shrink to fit. At accessibility sizes it's always the second, because `ViewThatFits` kept the wide layout there and cut both.

- [ ] **Step 5: `StationSign`, in place of the two cards**

Top to bottom: `FuelTag` with `GapLine` (15 pt medium) at the trailing edge, or under it when they don't fit; `SignPrice` 104 (14 above, 8 below); `TankCostRow` (label 15 pt `signSecondary`, amount 20 pt `signText`); then, if there are other fuels, a hairline with 12 above and below and a row for each, at least 46 high, with its tag and a 32 pt price, stacked at accessibility sizes. If the chosen fuel isn't sold, "Esta gasolinera no vende %@" in `signText` replaces gap, price and tank.

VoiceOver: tag, gap and price are one element (`StationSpeech.price`: «Diésel, 1,439 euros, barata, 0,065 bajo la media»), then the tank, then one element per fuel. It isn't a button. In `DetailBody` it's 16 pt from the sides, so −4 against the page's margin.

- [ ] **Step 6: Check and commit**

`swift test`: PASS. iPhone: `AccessibilityAuditTests/testDetail`, `testDetailWithLargestText`: PASS. Look: station 3213; one that doesn't sell the chosen fuel; one with GNC, for "€/kg".

```bash
git add -A && git commit -m "Put every fuel on one lit sign on the station page"
```

---

### Task 4: Held stations and the large pin

**Files:**
- Modify: `DesignSystem/Components/StationPeek.swift:24-138,194-286`, `Stations/PriceBoard.swift:59-72`, `Stations/StationCard.swift:15-26`, `Map/MapPins.swift:54-86`, `DesignTokens/PriceChip.swift:71-78`, `Metrics.swift:11-13`
- Delete: `DesignSystem/Components/PriceHeadline.swift`, `HeroPrice.swift`
- Test: `UITests/StationTouchTests.swift`

**Interfaces:**
- Consumes: `SignPrice`, `signPanel()`, `signPadding()`, `FuelTag` (Task 3).
- Produces: `struct Lift { let sideRoom: CGFloat; let cornerRadius: CGFloat; let color: Color }` with `static let row` (12, 16, `background`), `sign` (0, 30, `ColorTokens.sign`) and `onSign` (12, 16, `ColorTokens.sign`); `stationContextMenu(_:hours:isFavorite:lift:onToggleFavorite:onOpen:)` with `lift: Lift = .row`; `Text.raisingLast(_ digits: String, font: Font, last: Font, by: CGFloat) -> Text` (public, `DesignTokens`); the identifier "station" on list rows.

- [ ] **Step 1: Write a test that guards holding a row**

```swift
@MainActor final class StationTouchTests: XCTestCase {
    func testHoldingARowShowsItsMenu() { checkHolding("station") }

    private func checkHolding(_ identifier: String) {
        let app = openList()
        app.buttons[identifier].firstMatch.press(forDuration: 1)
        XCTAssertTrue(app.buttons["Compartir"].waitForExistence(timeout: 5))
        // The station's page has that button too, so make sure it didn't open.
        XCTAssertFalse(app.descendants(matching: .any)["directions"].firstMatch.exists)
    }
}
```

In an `XCTestCase` extension, for Task 10 too: `launch(_ arguments: [String] = []) -> XCUIApplication` adds `-FMSkipOnboarding YES -FMInitialTab list -AppleLanguages (es)`, and `openList()` launches and waits up to 30 s for a "station" button.

- [ ] **Step 2: Run it**

iPhone: `StationTouchTests`. Expected: FAIL until the rows carry the identifier. Add it in `PriceBoard` and `StationCard` and run again: PASS. It has to keep passing.

- [ ] **Step 3: Implement**

- `snapshotPreview(of:)` takes side room, corners and colour from the `Lift`. The modifier goes on a sign's padded content, before `signPanel()`, so pressing dims the text and the panel stays solid.
- `StationPeek`: the header on the page (`screenBackdrop()`), then a small sign with `FuelTag` and `SignPrice` 64. It copies the row's environment, so inside that copy set `backdropLight` and `backdropTouch` to nil and `isOnSign` to false. Otherwise it draws a piece of the page behind it.
- `raisingLast` is `PriceChip.digits`' code made shared. `HighlightedPin` uses it: callout bold condensed, the last digit caption2 bold condensed, raised 5.
- Delete `PriceHeadline`, `HeroPrice` and `Metrics.heroPrice`, which nothing uses any more.

- [ ] **Step 4: Check and commit**

`swift test`; iPhone: `StationTouchTests`: PASS. Look: hold a row in Gasolineras, Favoritos and Buscar. The preview has Chapa and a lit price, the row settles back in place, and a tap on the preview opens the station. On the map, the open station's large pin has its last digit raised.

```bash
git add -A && git commit -m "Light the price in the hold preview and raise the large pin's last digit"
```

---

### Task 5: The sign in Gasolineras

**Files:**
- Create: `Stations/CheapestSignView.swift`
- Modify: `Stations/StationListContent.swift:22-29`, `Stations/PriceBoard.swift:13,78-81`, `DesignSystem/Components/StationRow.swift:38-93,178-192`, `StationSpeech.swift`, `DesignSystem/Theme.swift:8-12`, `Layout/PanelColumn.swift`, `StationPeek.swift`, `ViewLayer/Resources/Localizable.xcstrings`
- Test: `UITests/StationTouchTests.swift`, `Tests/ViewLayerTests/SignTests.swift`

**Interfaces:**
- Consumes: `CheapestSign`, `bands(under:opened:)`, `StationListContent.sort` (Task 2); `SignPrice`, `signPanel()`, `StationSpeech.price` (Task 3); `Lift` (Task 4).
- Produces: `EnvironmentValues.isInPanel: Bool`, true inside `PanelColumn` and false again in the hold preview; `StationSpeech.sentence(_ summary: StationSummary, level: PriceLevel?, hours: HoursSummary, belowAverage: Decimal? = nil, change: PriceChange? = nil, street: String? = nil, isFavorite: Bool = false, format: DisplayFormat) -> String`; `CheapestSignView(sign: CheapestSign, isOpened: Bool, onOpenRest: () -> Void, onSelect: (StationID) -> Void, onToggleFavorite: (StationSummary) -> Void)`; `PriceBoard.unfolded: Decimal?`; the identifier "sign" on each station button on a sign.

- [ ] **Step 1: Write the failing tests**

In `SignTests`, for `SampleData.summaries[0]`:

```swift
@Test func aStationIsSpokenInTheOrderItsReadOnTheSign() {
    let summary = SampleData.summaries[0], format = DisplayFormat(locale: Locale(identifier: "es_ES")), gap = Decimal(string: "0.065")!
    let hours = HoursText.summary(for: summary.station.hours, status: summary.openingStatus, at: SampleData.now, format: format)
    let spoken = StationSpeech.sentence(summary, level: .cheap, hours: hours, belowAverage: gap,
                                        street: summary.station.address.street, format: format)
    #expect(inOrder(["Ballenoil", "1,859", PriceLevel.cheap.spokenName, GapLine.text(gap, format: format),
                     HoursLabel(hours).spokenText, format.distance(meters: 1400), "Ronda de Segovia"], in: spoken))
}
```

In `StationTouchTests`:

```swift
func testTappingTheSignOpensItsStation() {
    let app = openList()
    app.buttons["sign"].firstMatch.tap()
    XCTAssertTrue(app.descendants(matching: .any)["directions"].firstMatch.waitForExistence(timeout: 5))
}

func testHoldingTheSignShowsItsMenu() { checkHolding("sign") }
```

- [ ] **Step 2: Run them**

Expected: the first doesn't compile, the other two find no "sign".

- [ ] **Step 3: Stations on a sign**

- `StationRow` with `isOnSign`: name `signText`, details `signSecondary`, star `signAmber`. At accessibility sizes it shows its price only when `showsPrice`, or the sign would say it twice.
- `StationSpeech.sentence`: name, price with level and gap, hours, distance, change, street, "Favorita". `StationRow.spokenText` calls it without gap or street, so rows sound as today.

- [ ] **Step 4: `CheapestSignView`**

- Caption 13 pt `signSecondary`: "La más barata", or "Las más baratas" (new; `en-GB` "Cheapest") when several share it. Then `SignPrice` 76 with `GapLine` beside it (14 pt medium), 6 above and 12 below. Then `StationRow(showsPrice: false, logoSize: 36)` for each station. In a panel: no caption, price 64.
- One station: the whole sign is its button, `lift: .sign`. Ties: each station is its own button, `lift: .onSign`, the price is just text, and "N más" (`signAmber`, 44 pt tall) follows until it's opened.
- `signPanel()` goes on one outer container for both cases. Swapping two panels lets the old one put out the new one's light as it leaves.
- VoiceOver: caption and price are hidden. Each station button says `sentence` with `provinceLevel`, `belowAverage` and street, and keeps `stationRowActions`.

- [ ] **Step 5: The list under it**

`StationListContent` (the view) keeps `@State opened: Decimal?` and shows the sign 16 pt from the sides, then 12 pt below it `bands(under:opened:)`. The board shows when `content.sort == .cheapest` (the content's, not the view model's) at standard sizes, and never folds the `unfolded` price. Otherwise it's `StationCard` with the bands flattened. With no bands left, nothing is drawn under the sign.

- [ ] **Step 6: Check and commit**

`swift test`; iPhone and iPad: `StationTouchTests`; iPhone: `AccessibilityAuditTests/testStations`, `testStationsWithLargestText`: PASS. Look: one holder and a tie (try several fuels), "N más", "Más cerca" and "Medias" without a sign, a closed station with its moon, the largest text (long names wrap), the panel on iPad.

```bash
git add -A && git commit -m "Light the cheapest price at the top of Gasolineras"
```

---

### Task 6: The sign in Favoritos

**Files:**
- Create: `Favorites/FavoriteSign.swift`
- Delete: `Favorites/BestFavoriteCard.swift`
- Modify: `DomainLayer/UseCases/Favorites.swift:22-49,127-130`, `ViewModelLayer/Favorites/FavoritesViewModel.swift:17-20,122-141`, `Favorites/FavoritesHeader.swift:29`, `Favorites/FavoritesListContent.swift:27-56`, `Favorites/FavoritesScreen.swift:28`, `UITests/AccessibilityAuditTests.swift`
- Test: `Tests/DomainLayerTests/FavoritesAndSearchTests.swift`, `Tests/ViewModelLayerTests/FavoritesAndSearchViewModelTests.swift`

**Interfaces:**
- Consumes: `SignPrice`, `signPanel()`, `StationSpeech.sentence`, `Lift.sign`, `isInPanel`.
- Produces: `FavoritesResult.replacing(items: [FavoriteSummary], tankSize: Decimal) -> FavoritesResult`; `FavoritesContent.bestRow: FavoriteRow?`; `FavoritesContent.visibleRows(isEditing: Bool) -> [FavoriteRow]`; `FavoriteSign(best: BestFavorite, row: FavoriteRow, onOpen: () -> Void, onRemove: () -> Void)`.

- [ ] **Step 1: Write the failing tests**

```swift
// FavoritesAndSearchTests
@Test func theSignMovesOnWhenItsStationGoesAndATieGoesToTheFirst() async throws {
    let cache = FakeCache(stored: [madrid: [Fixtures.named("1", "Ballenoil", diesel: "1.859"), Fixtures.named("2", "Shell", diesel: "1.859"),
                                            Fixtures.named("3", "Repsol", diesel: "2.019")]],
                          freshness: [madrid: Freshness(snapshotDate: now, fetchedAt: now)])
    let result = try await ObserveFavorites(favorites: FakeFavorites(["3", "1", "2"]), cache: cache)
        .load(FavoritesRequest(product: .diesel, tankSize: 55))
    let items = result.items
    #expect(result.best?.summary.id == StationID("1"))
    #expect(result.replacing(items: [items[2], items[0], items[1]], tankSize: 55).best?.summary.id == StationID("2"))
    let left = result.replacing(items: [items[0]], tankSize: 50)
    #expect(left.best?.summary.id == StationID("3"))
    #expect(left.best?.fuelCost?.amount == Decimal(string: "100.95"))
    #expect(result.replacing(items: [], tankSize: 55).best == nil)
}

// FavoritesViewModelTests, favourites ["4", "2", "1", "3"], once loaded
@Test func theSignsStationIsInTheListOnlyWhileEditing() async throws {
    #expect(content.bestRow?.id == StationID("1"))
    #expect(content.visibleRows(isEditing: false).map(\.id.rawValue) == ["4", "2", "3"])
    #expect(content.visibleRows(isEditing: true).map(\.id.rawValue) == ["4", "2", "1", "3"])
    await harness.viewModel.remove(StationID("1"))
    #expect(harness.viewModel.state.content?.bestRow?.id == StationID("2"))
}
```

And a tenth audit, `testFavoritesWithLargestText`: `testFavorites` at `UICTContentSizeCategoryAccessibilityXXXL`.

- [ ] **Step 2: Run them**

`swift test --filter "FavoritesAndSearchTests|FavoritesViewModelTests"`. Expected: doesn't compile.

- [ ] **Step 3: The rules**

One function picks the cheapest (`min(by:)`, which keeps the first of equals) with its full tank. `ObserveFavorites.load` and `replacing` both use it, and `remove` and `move` call `replacing` instead of keeping the old `best`.

- [ ] **Step 4: `FavoriteSign`**

- Top to bottom: "La más barata" (13 pt); `StationRow(showsFavoriteStar: false, showsPrice: false, logoSize: 28)`; `SignPrice` 96 with `ChangeLabel` beside it unless the price is the same (10 above, 12 below); "Depósito lleno (%@): %@" (15 pt `signSecondary`). In a panel: no caption, price 64.
- One button (`onOpen`), identifier "sign", `lift: .sign`, `stationRowActions` with "Quitar de favoritos". VoiceOver: `sentence` with change and street, then the tank.
- It's a list row of its own above the others, 16 pt from the sides, no longer in `FavoritesHeader`.

- [ ] **Step 5: The rows under it**

`FavoritesListContent` takes `isEditing` and lists `visibleRows(isEditing:)`, with hairlines from those rows. `.onMove` only while editing, when the list's positions are the repository's.

- [ ] **Step 6: Check and commit**

`swift test`; iPhone: `testFavorites`, `testFavoritesWithLargestText`: PASS. Look: tap and hold the sign, "Editar" brings its row back, move and remove it, a single favourite, none sold.

```bash
git add -A && git commit -m "Show the cheapest favourite only on its sign"
```

---

### Task 7: Bars that stay on screen

**Files:**
- Create: `DesignSystem/TopBar.swift`
- Modify: `Stations/StationListScreen.swift:18-94`, `Stations/FuelTitleMenu.swift`, `Stations/LevelMenu.swift:17-22`, `Stations/ListHeader.swift:9-20`, `Favorites/FavoritesScreen.swift:19-42`, `FavoritesHeader.swift`, `FavoritesEditButton.swift`, `Search/SearchScreen.swift:28-55,144-177`, `UITests/AccessibilityAuditTests.swift:53-60`
- Test: `Tests/ViewLayerTests/TopBarTests.swift`, `UITests/StationTouchTests.swift`

**Interfaces:**
- Consumes: `isInPanel` (Task 5).
- Produces: `AppRouter.keepsTopBar(at: DynamicTypeSize) -> Bool`; `View.screenBackdrop(barIsGlass: Bool, @ViewBuilder topBar: () -> some View)`, called on the scroll view or list itself; `View.barGlass()`; the identifier "topBar".

- [ ] **Step 1: Write the failing tests**

```swift
// TopBarTests (@MainActor)
@Test(arguments: [(LayoutMode.tabs, DynamicTypeSize.xxxLarge, true), (.split, .large, true),
                  (.sideBySide, .large, false), (.tabs, .accessibility1, false)])
func theBarStaysWhereTheresRoomForIt(mode: LayoutMode, size: DynamicTypeSize, stays: Bool) {
    #expect(AppRouter(layoutMode: mode).keepsTopBar(at: size) == stays)
}

// StationTouchTests
/// Rows fade out under the bar, and a tap between its two pieces of glass would open one unseen.
func testATapBetweenTheBarsPiecesOpensNothing() {
    let app = openList()
    app.swipeUp()
    app.otherElements["topBar"].coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.5)).tap()
    XCTAssertFalse(app.descendants(matching: .any)["directions"].firstMatch.waitForExistence(timeout: 2))
}
```

- [ ] **Step 2: Run them**

Expected: the first doesn't compile, the second finds no "topBar".

- [ ] **Step 3: `TopBar.swift`**

The design suggested `safeAreaBar`. It was tried and dropped: on iOS 26.0 the glass turned nearly black with the dark sign under it. This fade held 11.5:1 for the bar's text in light and 6.6:1 in dark with the sign under it. The order of the modifiers matters.

```swift
/// Fades out what scrolls under the bar: gone by `clearTo` of the way up its last 60 pt, whole again 12 pt below it.
struct UnderBar: View {
    let clearTo: Double
    var body: some View {
        GeometryReader { proxy in
            let bottom = proxy.safeAreaInsets.top, bar = 60.0
            VStack(spacing: 0) {
                Color.clear.frame(height: max(0, bottom - bar * clearTo))
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: bar * clearTo + 12)
                Color.black
            }
            .ignoresSafeArea()
        }
    }
}
// scroll view → .mask { UnderBar(clearTo: barIsGlass ? 0.5 : 0) } → .screenBackdrop() →
// .safeAreaInset(edge: .top, spacing: 0) { the bar, 16 pt from the sides, 6 above and below, full width,
//     .contentShape(.rect).onTapGesture {}   ← takes the taps between its pieces
//     .accessibilityElement(children: .contain).accessibilityIdentifier("topBar").accessibilitySortPriority(1) }
```

The content starts 12 pt under the bar, 6 more than in the wireframes, so nothing is faded at rest. `barGlass()` is `.glassEffect(.regular.interactive(), in: .capsule)`, and nothing in a panel. `keepsTopBar` is false for `.sideBySide` and accessibility sizes: there each screen keeps today's header inside the scroll view, with the plain `screenBackdrop()`.

- [ ] **Step 4: Gasolineras** (`barIsGlass: !isInPanel`)

- Left: `FuelTitleMenu` at 25 pt bold condensed (scaled with `.title`), chevron 15 pt in the accent, sides 18, 48 high, on glass. In a panel 34 pt as today, sides 4.
- Right, one piece of glass, sides 6: order (`arrow.up.arrow.down`) and filter, 46 × 48 each, `textPrimary`; in a panel the accent and no glass. The order button has no text any more, so it keeps its label "Ordenar" with the current order as its value.
- First thing in the scroll view: `ListHeader` at 15 pt. `leadsIntoMenu` goes, since no menu follows it.

- [ ] **Step 5: Favoritos** (`barIsGlass: false`: its title is text on the page, so rows are gone at the bar's lower edge)

`ScreenTitle` 20 pt from the edge, and "Editar" / "Hecho" on glass, sides 18, 48 high, semibold `textPrimary`; in a panel plain and in the accent.

- [ ] **Step 6: Buscar** (`barIsGlass: !isInPanel`)

The title (48 high) and 8 pt under it the field: full width, 48 high, `barGlass()` instead of `pageCell`; in a panel it keeps `pageCell`. The scopes and results scroll under it.

- [ ] **Step 7: Audits**

A contrast issue is excused, like those under the tab bar, when its element crosses "topBar"'s lower edge (`minY` above it, `maxY` below). The bar's own controls never do, so they stay audited.

- [ ] **Step 8: Check and commit**

`swift test`; iPhone and iPad: `StationTouchTests`; iPhone: `testStations`, `testFavorites`, `testSearch` and the three largest-text audits: PASS. Look, on iPhone 17 with iOS 26.0 and 27.2: a long fuel name ("Gasolina 95 Premium"), pull to refresh, swipe to remove, the keyboard in Buscar, an iPhone sideways (scrolls away as today). Measure on pictures with the sign half under the bar: its text at least 4.5:1, its icons 3:1.

```bash
git add -A && git commit -m "Keep the fuel, order, filter and search field on screen as glass"
```

---

### Task 8: The map's controls and the welcome buttons

**Files:**
- Create: `Map/MapButtons.swift`
- Modify: `Map/MapScreen.swift:80-124`, `Onboarding/OnboardingScreen.swift:90-120`, `DesignSystem/Components/GlassButtons.swift:4-5,55`, `EmptyStateView.swift:39-40`

**Interfaces:**
- Produces: `MapButtons(showsHeatmap: Bool, onCenter: () -> Void, onToggleHeatmap: () -> Void)`.

- [ ] **Step 1: One piece of glass on the map**

A vertical capsule at the trailing edge with location above layers, each at least 44 × 48 to tap, icons in the accent, `.glassEffect(.regular.interactive(), in: .capsule)`. Labels, the selected trait and the large content viewer stay as on today's two buttons. In `topControls` the menus and status pill are a column on the left, the capsule is on the right, and the heat map's legend stays under both.

- [ ] **Step 2: Main buttons in tinted glass**

`OnboardingButton`: `.buttonStyle(.glassProminent)`, `.tint(accent.fill)`, label in `accent.onFill`, full width, as `DirectionsButton` does. `OnboardingButtonStyle` goes. Measure: the style adds its own padding, so set the label's height until the button is 52 pt tall in the simulator's accessibility tree at the default text size.

- [ ] **Step 3: The new rule, in the comments that state the old one**

"Glass is for controls that float over something that moves, and for a page's one main button."

- [ ] **Step 4: Check and commit**

iPhone: `testMap`, `testOnboarding`: PASS; iPad: `testMap`: PASS. Look: heat map on and off, the welcome steps with every accent (labels read), a custom yellow, the largest text.

```bash
git add -A && git commit -m "Join the map's two buttons and make the welcome buttons tinted glass"
```

---

### Task 9: Plates

**Files:**
- Create: `DesignSystem/Plate.swift`
- Modify: `DesignTokens/ColorTokens.swift`, `Detail/DetailBody.swift`, `Detail/HistoryCard.swift`, `Settings/SettingsList.swift`, `SettingsScreen.swift:20-61,195-235`, `LegalScreen.swift:14-52`, `AppearanceScreen.swift`, `Onboarding/OnboardingScreen.swift:192-242`
- Test: `Tests/ViewLayerTests/PageContrastTests.swift`

**Interfaces:**
- Consumes: `isShaded`, `PageProbe` (Task 1).
- Produces: `ColorTokens.plate`, `ColorTokens.plateRim`; `View.plate()`; `PlateRows { … }`, a plate of rows with hairlines between them.

- [ ] **Step 1: Write the failing test**

`everythingWrittenOnThePageReads` also takes `onPlate: Bool` (arguments `[.light, .dark], [false, true]`) and passes `onPlate ? ColorTokens.plate : nil` to the probe.

- [ ] **Step 2: Run it**

Expected: doesn't compile. With the wireframe's dark plate (`0xFFF8EB` at 5.5 %) it fails at 3.54.

- [ ] **Step 3: The colours**

`plate = Color(light: 0xFFFFFF, 0.46, dark: 0x33312D, 0.45, highLight: 0xFFFFFF, highDark: 0x33312D)`. In dark mode it's greyer than in the wireframes, so it dims the page where it's brightest. `plateRim`: white at 75 % in light, `0xFFF8EB` at 10 % in dark. Run it again: PASS, lowest 4.86 in light and 4.63 in dark.

- [ ] **Step 4: `plate()` and `PlateRows`**

`plate()`: sides 18, corners 26, 0.75 pt rim; when not `isShaded`, solid `ColorTokens.surface`. `PlateRows`: 4 pt above and below, each row full width and at least 56 high (32 plus 12 above and below), `RowSeparator` between them, `Group(subviews:)` as `SettingsSection` does now.

- [ ] **Step 5: Price history**

On a plate 16 pt under the sign and 16 from the sides, 16 pt above and below its content.

- [ ] **Step 6: Settings and the welcome list**

- `SettingsList` becomes a `ScrollView`, since a `List` draws its own backgrounds and hairlines. Its title scrolls away, in a 48 pt row 6 pt from the top, level with Favoritos' and Buscar's. `SettingsSection`: `PlateRows` 16 pt from the sides, 26 pt under the plate before. A label is 15 pt medium, 36 pt from the sides, 8 above its plate, and 14 under the title or 26 under the plate before.
- Outside a `List`, a picker loses its label and a button turns accent. So pickers go inside `LabeledContent` with `.labelsHidden()`, and row buttons get `.buttonStyle(.plain)`.
- `ProvincePicker` (a lazy stack on one plate, still `.searchable`), `LegalScreen` (the version stays under the plates) and `FuelStep` use the same pieces. `SettingsRow` goes.

- [ ] **Step 7: Check and commit**

`swift test`; iPhone: `testDetail`, `testSettings`, `testOnboarding`, `testDetailWithLargestText`; iPad: `testSettings`: PASS. Look: every page in Ajustes, typing in the tank field with the keyboard up, searching for a province, the history's calendar, Increase Contrast (solid plates).

```bash
git add -A && git commit -m "Put the price history and settings on see-through plates"
```

---

### Task 10: The iPad's glass panel

**Files:**
- Create: `DesignSystem/Backdrop/PanelCoat.swift`
- Modify: `Backdrop.metal`, `Chapa.swift` (`prepare`), `ScreenBackdrop.swift`, `Layout/PanelColumn.swift`, `PanelTabSwitcher.swift:13-38`, `SplitRootView.swift:30-33`, `CollapsiblePanes.swift:22`, `StackedPanes.swift:28`, `DesignSystem/Components/StatusPills.swift:18`, `Settings/SettingsScreen.swift:65-81`, `Map/ResizeReportingMapView.swift`, `PinMap+Coordinator.swift:91-110,201-224`, `Stations/StationListScreen.swift`, `Search/SearchScreen.swift`
- Test: `UITests/PanelTests.swift`

**Interfaces:**
- Consumes: `isInPanel`, `isShaded`, `Chapa`.
- Produces: `PanelCoat(light: Double, dark: Double)`; the identifiers "panel" on `PanelColumn` and "pin" on every pin VoiceOver can reach.

- [ ] **Step 1: Write the failing test**

```swift
@MainActor final class PanelTests: XCTestCase {
    func testPinsUnderTheSidebarAreSilentUntilItsHidden() throws { try checkPins() }

    private func checkPins(_ arguments: [String] = []) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        let app = launch(arguments)
        XCTAssertTrue(app.buttons["pin"].firstMatch.waitForExistence(timeout: 30))
        let panel = app.otherElements["panel"].frame
        XCTAssertFalse(try pins(in: app).contains { panel.contains($0) })
        app.buttons["Ocultar lista"].tap()
        sleep(2)
        XCTAssertTrue(try pins(in: app).contains { panel.contains($0) })
    }
}
```

`pins(in:)` returns the centre of every "pin" button in one `app.snapshot()`; asking for them one by one takes minutes.

- [ ] **Step 2: Run it**

iPad: `PanelTests`. Expected: once pins and panel have their identifiers, FAIL at `XCTAssertFalse`: pins under the sidebar are still read out.

- [ ] **Step 3: The map's visible part**

- The region already follows the map's margins. The width reported with it becomes that of `mapView.bounds.inset(by: mapView.layoutMargins)`.
- `ResizeReportingMapView` reports when that rectangle changes, not only the size: also from `safeAreaInsetsDidChange()` and `layoutMarginsDidChange()`.
- A pin is an accessibility element, with the identifier "pin", only while its point is inside that rectangle. Set it in `configure` and again each time the viewport is reported.

- [ ] **Step 4: Glass instead of a page**

`Backdrop.metal`:

```metal
// The side panel's glass. A thin coat of the page's colour keeps the map underneath from troubling the
// text; where it's touched, the coat takes the colour of the sky at that height.
[[stitchable]] half4 coat(float2 position, float4 bounds, float dark, float thickness,
                          float3 finger, float2 wake, device const float *rings, int ringCount) {
    Surface surface = touched(position, finger, wake, rings, ringCount);
    float height = saturate((position.y - bounds.y) / bounds.w), light = saturate(surface.light);
    float3 day = mix(float3(0.965, 0.957, 0.937), dusk(float3(0.640, 0.890, 1.000), float3(1.000, 0.865, 0.930), float3(1.000, 0.860, 0.620), height), 0.95 * light);
    day += surface.prism * float3(0.10, 0.00, -0.12);
    float3 night = float3(0.110, 0.106, 0.098) + dusk(float3(0.020, 0.125, 0.330), float3(0.170, 0.055, 0.200), float3(0.260, 0.120, 0.005), height) * light;
    night += surface.prism * float3(0.07, 0.00, -0.09);
    // It thickens before its colour darkens, or the text dips under 4.5:1 on the way.
    float alpha = mix(thickness, 0.94, saturate(2.5 * light));
    return half4(half3(legible(mix(day, night, dark), dark)) * alpha, alpha);
}
```

- `PanelCoat` draws it as `Backdrop` draws the page: a `TimelineView` paused unless a touch is moving, the pose offset by its global frame. Not `isShaded`: solid `ColorTokens.background`, no light. `Chapa.prepare()` compiles it too.
- `ScreenBackdrop` with `isInPanel` draws nothing. On iOS: `.scrollContentBackground(.hidden).containerBackground(.clear, for: .navigation)`, because a `NavigationStack` paints its own background. It still reports the scroll to an outer light if there is one.
- `PanelColumn` stops drawing a page. In the split view it gets `.background { PanelCoat(light: 0.6, dark: 0.45).ignoresSafeArea() }`; in `CollapsiblePanes` and `StackedPanes`, `.screenBackdrop()`, so those look the same until Task 11.
- `SettingsScreen` sets `isInPanel` again on its destinations, which don't inherit it and would draw Chapa over the glass.

- [ ] **Step 5: Nothing else is glass inside**

`PanelTabSwitcher`: no `GlassEffectContainer` or `glassEffect`, `pageCell` in a capsule, 54 high, 16 pt from the sides and top. `UpdatingPill` in a panel: `ColorTokens.surface` instead of glass.

- [ ] **Step 6: Cure the list that never rests**

On an iPad with a keyboard the list redraws for ever at some scroll positions, on `main` too: the focus system keeps looking for something to focus. `.focusable().focusEffectDisabled()` on the scroll views of Gasolineras and Buscar stops it. Measure at rest at the top and after 8 uneven scrolls (61, 97, 143, 211 pt and again):

```bash
PID=$(pgrep -f "$UDID.*FuelMasterRebirth.app/FuelMasterRebirth" | head -1)
ps -o time= -p $PID; sleep 5; ps -o time= -p $PID     # CPU seconds before and after
```

Expected: under 4 % at every stop. Without the cure, some sit at 8 to 15 %.

- [ ] **Step 7: Measure the text over the busiest map**

Heat map on, over Madrid, light and dark, at rest and with a finger held on the panel. Compare the ink with the pixels around the letters, on the lightest and the darkest place under the panel. Expected, as in the trial: at least 4.57 at rest and 4.51 touched in light, 4.68 touched in dark. If it's lower, thicken the coat in steps of 0.05.

- [ ] **Step 8: Check and commit**

`swift test`; iPad: `PanelTests`, `StationTouchTests`, all ten audits: PASS. Look, on iPadOS 26.5 and 27.2: every tab in the panel, Ajustes to Apariencia and back (the two pages don't show through each other), centring on a station and a group, a tap on an empty place in the panel (nothing opens), hiding the panel, narrow windows as before.

```bash
git add -A && git commit -m "Turn the iPad's panel into glass over the map"
```

---

### Task 11: Our own glass panel

For the open Duo both ways round, narrow iPad windows and an iPhone sideways. If it doesn't work out, these keep today's opaque panel on Chapa, which is where Task 10 leaves them.

**Files:**
- Create: `Layout/PanelGlass.swift`
- Delete: `Layout/PaneClip.swift`
- Modify: `Layout/CollapsiblePanes.swift:20-51`, `StackedPanes.swift:18-43`, `DesignSystem/Theme.swift`, `Map/MapScreen.swift:25-46`, `Map/PinMap.swift:10-64`, `PinMap+Coordinator.swift`
- Test: `UITests/PanelTests.swift`

**Interfaces:**
- Consumes: `PanelCoat`, the visible part of the map (Task 10).
- Produces: `View.panelGlass()`; `EnvironmentValues.mapCover: EdgeInsets`, the part of the map a panel covers.

- [ ] **Step 1: Write the failing tests**

```swift
func testPinsUnderOurOwnPanelAreSilentUntilItsHidden() throws { try checkPins(["-FMFakeFold", "YES"]) }

func testThePanelComesBackWhereItWas() throws {
    try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
    let app = launch(["-FMFakeFold", "YES"])
    app.otherElements["panel"].swipeUp()
    let row = app.buttons.matching(identifier: "station").allElementsBoundByIndex.first { $0.isHittable }!
    let label = row.label, frame = row.frame
    app.buttons["Ocultar lista"].tap()
    app.buttons["Mostrar lista"].tap()
    sleep(2)
    XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == %@", label)).firstMatch.frame, frame)
}
```

- [ ] **Step 2: Run them**

iPad: `PanelTests`. Expected: the first FAILS, because the map doesn't run under this panel and nothing is there once it's hidden at its old width. The second passes, and has to keep passing.

- [ ] **Step 3: `panelGlass()`**

Clip to corners of 34; behind it `Color.clear.glassEffect(.regular.tint(ColorTokens.background.opacity(0.5)), in: .rect(cornerRadius: 34))` with `PanelCoat(light: 0.45, dark: 0.3)` clipped to the same shape over it. Its whole shape takes taps and drags (`contentShape` and an empty tap), so none reach the map.

- [ ] **Step 4: The map runs under it**

`CollapsiblePanes`, instead of the `HStack`:

```swift
MapPane()
    .environment(\.freeTopInset, freeTopInset)
    .environment(\.mapCover, EdgeInsets(top: 0, leading: router.isPanelCollapsed ? 0 : panelWidth, bottom: 0, trailing: 0))
    .accessibilityHidden(detailCoversMap)
    .overlay(alignment: .leading) {
        PanelColumn(router: router)
            .panelGlass()
            .padding(margins)   // 14 all round; on an iPhone sideways 8 above and 0 elsewhere
            .frame(width: panelWidth)
            // Moved out of sight, never removed: its scroll position and search text survive.
            .offset(x: router.isPanelCollapsed ? -(panelWidth + 80) : 0)
            .allowsHitTesting(!router.isPanelCollapsed)
            .accessibilityHidden(router.isPanelCollapsed)
            .ignoresSafeArea(.container, edges: freeTopInset > 0 ? .top : [])
    }
```

`StackedPanes` the same way: the map fills the screen with `mapCover.bottom = panelHeight` (0 when hidden); the station page stays over the top, `fold.minY` tall; the panel sits at the bottom with `.padding(14).padding(.top, fold.height).frame(height: panelHeight)`, offset down by `panelHeight + 80` when hidden.

- [ ] **Step 5: The map leaves that part out**

- `MapScreen`: `.padding(mapCover)` on the top controls and the bottom pills.
- `PinMap` gets `covered: EdgeInsets` and sets `mapView.layoutMargins` to its leading and bottom. Compare with the last value set, kept in the coordinator. The getter adds the safe area, so comparing with it sets the margins on every update.

- [ ] **Step 6: The open Duo's rows**

On an iPhone Duo with iOS 27.1 or later, opened: the rows stop 104 pt short of the panel's right edge. The likely cause is the 84 pt the system reserves at the display's right, which the panel's screens inherit. Try `.ignoresSafeArea(.container, edges: .trailing)` on `PanelColumn` and measure: they should end 20 pt from the panel's edge. If the simulator won't unfold (`fold open` failed on 2026-12-25 with "The simulator reported no panel table"), leave the bug as it is and say so in the hand-over.

- [ ] **Step 7: Check and commit**

`swift test`; iPad: `PanelTests`; iPhone: `AccessibilityAuditTests/testStations`: PASS. Look, with `-FMFakeFold YES`, with `-FMFakeFoldAcross YES` too (iPad in landscape), in a narrow iPad window and on an iPhone sideways: controls clear of the panel, centring in the visible part, a tap on the panel's empty places does nothing, the station page over the map's half edge to edge, Reduce Transparency solid. Measure the text as in Task 10, Step 7: at least 4.55 in light and 4.77 in dark.

```bash
git add -A && git commit -m "Float our own panel over the map as glass"
```

---

### Task 12: Check everything together

**Files:** whatever the checks turn up, each fix with a test where one can hold it.

- [ ] **Step 1: Every test**

At the same time: `swift test`; every UI test on iPhone 17 (27.2); every UI test on iPad Pro 13-inch (26.5). Expected: all pass. Also the app and Watch schemes in Release, without new warnings.

- [ ] **Step 2: Every screen**

Pictures of Gasolineras, a station, Favoritos, Mapa, Buscar, Ajustes and its pages, and the welcome steps:

| | Light and dark | Largest text | English |
|---|---|---|---|
| iPhone 17, iOS 26.0 and 27.2 | all | all | all, on 27.2 |
| iPhone 17 sideways | all | Gasolineras | – |
| Closed, open and turned Duo, 27.1 | all | Gasolineras, a station | – |
| iPad, full and narrow, 26.5 and 27.2 | all | Gasolineras, a station | – |

Compare them with the wireframes and the design's rules. Loading, empty, offline and failed states look as today on the new page. Then once each: VoiceOver reads the bar before the page and each sign as one station; Reduce Transparency; Increase Contrast; Reduce Motion; Differentiate Without Colour (the arrow stays beside the price).

- [ ] **Step 3: Speed**

At rest on every tab, under 1 % CPU on iPhone and iPad (Task 10, Step 6 has the command). Scroll the list for 10 s on this branch and on `main`, both in Release, recorded with Instruments' Animation Hitches: no more hitches than `main`.

- [ ] **Step 4: Hand over**

Commit what was fixed. Show the pictures, and list what only a real iPhone can tell: how the touch feels, 120 Hz and battery (the `Info.plist` key goes if either is bad), Low Power Mode, and an iPhone 11 if there's one. If the page is slow there, draw it at a lower resolution first. The App Store and README pictures are retaken when this ships.
