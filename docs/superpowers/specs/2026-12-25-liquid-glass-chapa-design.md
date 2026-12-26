# Liquid Glass look on shaded pages

For approval · 2026-12-25 · branch `feature/liquid-glass-shading`

- Wireframes: [liquid-glass-wireframes.html](../../design/liquid-glass-wireframes.html), in light and dark, with A picked under "The other screens"
- The background alone, before and after: [shaded-backdrop-before-after.jpg](../../design/shaded-backdrop-before-after.jpg)

## In short

1. Every page is drawn on **Chapa**: car paint under forecourt lights, shaded by the GPU. It gives way and lights up under a finger.
2. The controls people need while scrolling become glass and stay on screen.
3. The cheapest price is a lit sign: first in the list, on the station page and in Favoritos.
4. On iPad and the open Duo, the panel beside the map turns to glass over the map.
5. Everything stays at least as readable as today: 4.5:1 for all text, even under a touch.

## What was asked for

> Review the design of the app, wireframe a more Liquid Glass look and let's try to move away from plain backgrounds into shaded ones, the iPhone has a GPU and we'll use it.

> […] the background should animate when the user interfaces with the items, reacting beautifully to touches and drags

> Go with A and the wireframes look ok

So two things are decided: Chapa is the background, and the screens are laid out as in the wireframes. The rest was filled in while writing this. Whatever changes what people see or do is numbered under [Calls to check](#calls-to-check); smaller details are in the rules after it. Any of it can still change.

**It fails if**

- a price or its station is harder to read than today, in light or dark, at any text size;
- the page moves by itself, or draws attention away from the prices;
- taps, swipes, holds or scrolling get slower or get lost;
- glass ends up on everything: on top of other glass, or on things that don't float;
- iPad or Duo problems fixed earlier come back.

**Not part of this:** the small map pins, the heat map, the tab bar, the Duo's sideways price board, the widgets, the Watch app and the icon. The App Store pictures, and the README's copies of them, get retaken when the new look ships.

## Screen by screen

| Screen | Today | New |
|---|---|---|
| Gasolineras | The fuel, order and filter scroll away. The cheapest price is the first line of the board. | The fuel (left) and order + filter (right) stay on screen as two pieces of glass. Under them: "Cerca de ti · 3 km · 23 estaciones", the sign with the cheapest price, and the board from the second price on. |
| Station | The price is plain 44 pt text. The other fuels are on a sign below the chart. | One sign for every fuel: the chosen one on top at 104 pt, with its gap to the average and the full tank, and the others under it. Then the price history on a see-through plate. The bars stay as they are. |
| Favoritos | The cheapest is on a sign and again in the list. | Only on the sign. "Editar" is glass and stays on screen with the title. |
| Mapa | Location and layers are two buttons. | They share one piece of glass. |
| Buscar | The title and field scroll away. | They stay, the field as glass, and the results pass under them. |
| Ajustes | Rows with hairlines on the page. | Rows on two see-through plates. The title still scrolls away. |
| Welcome | A flat orange button. | A tinted glass button. |
| iPad and open Duo | An opaque panel. | A glass panel with the map showing through. |

Loading, empty, offline and failed states look as they do today, on the new page. Sizes and colours are in the wireframe file's styles. Where a number there and here differ, this document wins.

## Calls to check

**Signs**

1. **Ties.** The list's sign is the board's first price. When several stations share it, the caption reads "Las más baratas" and the sign lists them under the price. It holds up to five. With more it shows four and "N más", which opens the rest under the sign as a normal line of the board.
2. **When it shows.** With the order "Más barata" and the filter "Todas" or "Baratas". Otherwise the rows look as they do today.
3. **Closed stations.** The cheapest keeps the sign when it's closed, with the moon and its hours, as in the rows.
4. **The average.** The list's sign compares its price with the average of the station's own province, as the station's page does. The list's average mixes every province it has loaded, so near a border the two screens would disagree. If tied stations are in different provinces, the sign leaves the gap out.
5. **Always amber.** Digits on a sign are always amber. Green and red are only for the gap and the change since yesterday. Today Favoritos turns green when the price is cheap.
6. **Favoritos.** The sign takes over what the cheapest station's row did: tap to open, hold for the menu, and its hours, distance and change since yesterday. While editing, that station also gets its row back, so it can be moved or removed.

**iPad, Duo and small spaces**

7. **Same panel everywhere.** The open Duo (both ways round), narrow iPad windows and an iPhone held sideways get the same glass panel as the iPad.
8. **The glass reacts too.** There is no shaded page behind the panel, so a touch lights up the glass itself, with the same glow and ring.
9. **Station pages stay as they are there:** edge to edge on Chapa. Only the panel turns to glass.
10. **When there's too little room.** On an iPhone held sideways, and at the accessibility text sizes, the top of the screen scrolls away as today instead of staying over the list.

**Smaller ones**

11. All the pages inside Ajustes and the welcome fuel list get plates. "Siguiente" and "Usar mi ubicación" become tinted glass like "Empezar".
12. The preview shown when holding a row gets Chapa and a lit price.
13. Signs drop "€/l" but keep "€/kg", which is the exception. If a station doesn't sell the chosen fuel, its sign says so in place of the price.
14. The large map pin raises its last digit, as the small ones already do.
15. The app asks for 120 Hz on iPhones that have it, so the light keeps up with the finger. This can cost battery, so it's checked on a real iPhone before it stays.
16. The 95 and gas tags get a deeper green and blue. White on them is 3.4:1 today, and the tag now heads the sign.

## The page

Built in the trial and kept as it is:

- **Touch:** the page dips and lights up in the colour of its sky at that height: blue at the top, then rose, amber at the bottom.
- **Drag:** the light follows the finger and leaves a groove that closes behind it.
- **Lift:** the page springs back and sends out a ring, which carries on over the page a tap opens.
- **Sign:** its amber light falls on the page around it.
- It only watches touches, so taps, swipes, holds and scrolling never wait for it.
- With no touch and no scrolling, nothing is redrawn.
- It's flat with Reduce Transparency or Increase Contrast, and still with Reduce Motion or in Low Power Mode.
- The map stays the map: touches there don't light it up.

Still to do: Película, Relieve and the trial's picker in Apariencia go. A debug launch argument keeps the flat page, because the accessibility audits need it. 120 Hz takes the `CADisableMinimumFrameDurationOnPhone` key in `Config/Info.plist`.

## Rules

**Signs**

- One per page, dark in light and dark mode: 16 pt from the sides, corners of 30 pt, padding of 18 pt above and below and 20 pt at the sides.
- Price sizes: list 76 pt, station 104, Favoritos 96, inside the panel 64, other fuels 32. The last digit is raised and the digits glow softly.
- Everything on a sign uses the sign's own colours, never the app's accent, which is too dark there in light mode. On it amber reads at 9.5:1, green 12.7:1, a light red 6.6:1 and grey 7.1:1.
- Tapping a sign opens its station. With ties, each station on it is its own button. The sign on the station page isn't a button.
- Pressing one dims its text like a row's, while the panel stays solid. Holding one lifts the whole sign with its own corners, or just the station held when there are ties.
- In Favoritos the change sits to the right of the price, written as in the rows. Hours and distance go under the name. If two favourites tie, the first in the user's order gets the sign, as today. With no priced favourite there is no sign.

**Glass**

- For controls that float over something that moves: the fuel, order and filter at the top of the list, the search field, "Editar", the map's controls, the status pills and the tab bar. Also for a page's one main button, tinted: "Cómo llegar", "Empezar".
- Never on content (rows, signs, plates, the chart), and never on other glass.
- This replaces the rule in the code today, which keeps glass for controls over the map.

**Plates**

- A plain see-through fill, not glass: 16 pt from the sides, corners of 26 pt, rows as tall as today. Used for the price history and the settings pages.
- Station rows and price lines stay straight on the page with hairlines, without cards.

**Contrast**

All text keeps 4.5:1 or more in light and dark, with a finger or a ring under it, on the page, plates, signs and glass. The page guarantees it already. Four places don't yet:

- **Plates in dark mode.** Laid over the page at its brightest, the wireframe's plate drops grey text to 4.3:1 and the purple accent to 3.9:1 (calculated). Under a plate that light, the page can't go above a luminance of about 0.022; its limit is 0.0325 now.
- **Custom accents.** They're tuned against the app's old greys. On Chapa's limits they can drop to 4.3:1 in light and 4.4:1 in dark, so they get tuned against those limits.
- **The glass bars.** The dark sign scrolls under them. Their text has to stay readable then too, and ink of a fixed colour doesn't follow glass that turns dark.
- **The panel's glass.** What's behind it can't be calculated, so it gets measured on pictures, over the busiest map with the heat map on.

## iPad, Duo and landscape

- **iPad** keeps the system's sidebar, which is glass already; only the page inside it goes. Tried in the simulator: the map shows through and the text looked clear in light and dark.
- **The others** need a panel of our own with the same look: 14 pt from the edges, corners of 34 pt, glass tinted with the page's colour. On a turned Duo it floats below the fold.
- **The map runs under the panel.** Centring on the user, a station or a group lands in the middle of the part that's visible; on iPad, centring on the user already does. What the map loads, groups and reads out counts only that part, and pins under the panel can't be tapped.
- **Inside the panel nothing else is glass:** the tab switcher, the fuel title (34 pt), order and filter and the search field are plain. The fuel row still stays put, and rows fade out under it. The sign has no "La más barata" caption.
- **A bug to fix on the way:** on the open Duo the rows stop 104 pt short of the panel's right edge, apparently because the panel's screens inherit the 84 pt the system reserves at the right of the display. It happens on `main` too.

## Accessibility

- At accessibility text sizes the top of the screen grows and scrolls away, and order and filter fold into one button, as today. The stations under the sign are plain rows, also as today.
- The sign's price grows with the text until it fills the width. When the gap no longer fits beside it, it goes under it.
- A sign reads as one element per station: price, level, gap, hours, distance and street, with the row's actions. The order button reads out the current order.
- With Reduce Transparency or Increase Contrast, plates are solid and the panel's glass doesn't light up.
- Differentiate Without Colour keeps its arrow beside the price.

## Approaches

**Background.** All three were built, compared and measured. The times are for drawing one frame in its heaviest case, at iPhone and iPad size, on a Mac with an M1 Pro.

| | What it gives and what it costs | iPhone / iPad |
|---|---|---|
| **A · Chapa** (chosen) | The calmest behind prices, and it ties the icon's blue to the sign's amber. Less showy than B. | 1.0 / 1.6 ms |
| B · Película | The showiest, but its colours compete with the price colours. | 1.0 / 1.5 ms |
| C · Relieve | Made from the prices nearby, but hard to notice, and it takes the longest to draw. | 1.7 / 3.0 ms |

**Layout.** Changing only the background would be quicker and safer, but the fuel and filter would still scroll away and the cheapest price wouldn't stand out. The wireframed layout (chosen) touches every screen and the iPad and Duo panels, so the riskiest part goes last.

## Known traps

- **The Duo can't use the split view:** it crashed there. Tying that view's column to a measured width also made it lay itself out forever.
- **Titles stay at one height** in every tab, with the system's navigation bars hidden. The system's search field doesn't show in that setup, so Buscar keeps its own.
- **The Duo moves the system's bars to its side by itself.** The station page keeps the system's bars so that this goes on working.
- **Pages inside Ajustes open through a path.** A plain link in the iPad's sidebar opened them over the map, with no way back.
- **Sliding between see-through pages** (Ajustes to Apariencia in the glass panel) may show both at once. If it does, they fade instead.
- **The hold preview copies the page's environment.** It has to start its own light, or it draws a piece of the page behind it.
- **New texts** go in the String Catalogs in Spanish and English (UK).

## How it's checked

- **Unit tests** for the sign's rules (order, filter, ties, two provinces, more than five), the same gap in the list and on the station page, Favoritos' rows with and without editing, and the touch motion.
- **A contrast test** that draws the page with touches, in light and dark, with and without a plate, and fails under 4.5:1 for any text colour. The trial's version of it covered 760 pictures of Chapa; the lowest was 4.50:1.
- **The nine accessibility audits**, on iPhone and iPad, with the flat page, because Xcode reports false contrast failures on shaded ones. Rows passing under the top bar are excused like those under the tab bar.
- **By eye:** every screen in light and dark, Spanish and English, standard and largest text; on iPhone, the closed, open and turned Duo, an iPhone sideways, and iPad in full and narrow windows; on iOS 26 and 27.
- **Speed:** no processor use at rest, and scrolling as smooth as on `main`.
- **What only a real iPhone can tell:** how the touch feels, 120 Hz, battery and Low Power Mode. An older one too if possible, as iOS 26 goes back to the iPhone 11. If the page is too slow there, the first thing to try is drawing it at a lower resolution.

## Left to the builder

- How the bars that stay on screen are made. Suggested: `safeAreaBar` with a soft scroll edge, which doesn't need the navigation bars back.
- How plates keep their contrast: a lower limit for the page in dark mode, or a fainter plate.
- How the panel's glass is lit, and whether the panel's margins shrink on an iPhone held sideways.
- Whether the launch screen's colour moves towards Chapa, so that opening the app doesn't flash.
- Spacing the wireframes don't settle, and the names of types and files.

## Order of work

Each step leaves the app complete, so the work can stop after any of them.

1. **Page:** Chapa alone, the flat-page argument (listed in the README), 120 Hz, custom accents, the contrast test.
2. **Signs:** station, list, Favoritos, the hold preview.
3. **Glass:** the bars that stay on screen, the map's buttons, the welcome buttons. Inside the panel the bars are plain from the start, so step 5 doesn't undo them.
4. **Plates:** price history and settings.
5. **Glass panel:** iPad first, then our own for the other layouts. If it doesn't work out, today's opaque panel stays, on Chapa.
