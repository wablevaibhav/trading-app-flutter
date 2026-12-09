# Trading App (Flutter)

A simulated Indian-equities trading app: watchlists, a live mock market feed, a Buy/Sell ticket with wallet validation, and a live P&L holdings view. No backend; everything runs and persists on device.

## Screenshots

| Watchlist | Market | Ticket | Confirmation | Holdings |
| --- | --- | --- | --- | --- |
| <img src="docs/screenshots/watchlist.jpg" width="170"> | <img src="docs/screenshots/market.jpg" width="170"> | <img src="docs/screenshots/ticket.jpg" width="170"> | <img src="docs/screenshots/confirmation.jpg" width="170"> | <img src="docs/screenshots/holdings.jpg" width="170"> |

## Run

```bash
flutter pub get && flutter run
```

Built on Flutter stable 3.50 (UI imports come from `package:material_ui`, which Material was split into). Works on iOS, Android, macOS and web (`flutter run -d chrome`).

Tests: `flutter test` (money, validation, portfolio maths, watchlists, feed, and an end-to-end widget flow).

## Features

| Tab | What it does |
| --- | --- |
| **Watchlist** | Create / rename / delete multiple watchlists. Add stocks via a picker, drag the handle to reorder, remove with undo. Empty state when a list has no stocks. Persisted. Tap a row to open the ticket for that stock. |
| **Market** | Live LTP, change and change % for all 10 stocks with a green/red flash on each tick. Speed icon opens the tick-rate control (0.5 to 50 ticks/s per stock, with a stress preset). The header shows measured ticks/s. |
| **Holdings** | Qty, avg cost, LTP, value and P&L (₹ and %) per row, aggregate summary on top, sort by P&L (default, descending) / Symbol / Value (tap the active chip to flip direction). Tap a row to open a Sell ticket. Order history and "Reset account" are in the app bar. |
| **Ticket** | Buy/Sell a whole-number quantity. Live LTP and projected order value update as the price moves. Inline errors for empty/zero/negative/fractional quantity, insufficient balance and over-selling. Executes at the LTP read at the instant you tap submit, then shows a confirmation. |

Stocks: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK. Starting wallet: ₹10,00,000.

## Architecture

```
lib/
  core/        money formatting, theme, AppScope (InheritedWidget with the services)
  domain/      plain models: Stock, Quote, Order, Holding, Watchlist
  data/
    market/    MarketFeed - the mock feed, single source of prices
    storage/   KeyValueStore seam (SharedPreferences / in-memory for tests)
  features/    watchlist/, market/, trade/ (ticket, confirmation, portfolio), holdings/
  widgets/     LiveQuoteCell, QuoteTile, EmptyState
```

State management is deliberately plain Flutter (`ChangeNotifier`, `ValueNotifier`, `ListenableBuilder`), so there are no extra dependencies beyond `shared_preferences`.

### Realtime design

* **One notifier per symbol.** `MarketFeed.quote('TCS')` is a `ValueListenable<Quote>`. Rows bind to their own symbol, so a TCS tick rebuilds only TCS's price cell, never the list or sibling rows.
* **Binding by symbol, not index.** Watchlist rows are keyed by symbol, so reordering or removing can never attach one stock's ticks to another row. Two watchlists containing the same stock read the same notifier and so always show identical prices.
* **Coalesced under load.** A single 100 ms timer drives all stocks. Each wake-up computes how many ticks are due at the configured rate, applies them all, and notifies **once per stock**. At 50 ticks/s per stock the UI does about 10 updates/s per row instead of 50, with no frame flood.
* **Always current.** The feed is app-global and a widget reads the current value when it mounts, so returning to a screen never shows stale prices. The timer pauses while the app is backgrounded.
* **Holdings.** `HoldingsViewModel` listens only to held symbols, recomputes the summary and ranking at most once per event-loop turn, and publishes the ranking only when it actually changes. The list therefore doesn't rebuild on ordinary ticks, while each row updates its own numbers. Summary and rows are computed from the same quote values, so the total always equals the sum of the rows.

### Money

All amounts are **integer paise**; quantities are integers. There is no `double` in any money path (the feed uses doubles only to *generate* a price, which is rounded to a 5-paise tick). Percentages are computed as integer basis points, rounded half away from zero. A holding stores its total cost basis; average cost is derived from it, so `invested`, `value` and `P&L` always reconcile exactly. Partial sells release basis proportionally.

### Edge cases handled

* Validation shared by the form and the executor, so the UI can't pass something the engine rejects. The price is re-read at submission and checked again.
* Double-tap protection on submit; a price that moves after the button is tapped uses the price at tap.
* Corrupt or unreadable persisted data falls back to defaults instead of crashing.
* Watchlist names must be non-empty, at most 30 characters and unique (case-insensitive). Unknown symbols in stored data are dropped.
* Deleting all watchlists is respected across restarts (the default list is only seeded on first launch).

## Notes / assumptions

* Selling credits proceeds to the wallet (the brief only specifies the holdings deduction; this keeps the wallet consistent).
* Mock prices restart from their base values on each launch, while holdings, wallet and orders persist.
* Bottom-nav pages are built only while visible, so hidden tabs never process ticks.
