# Tickbook - Trading App Flutter Assignment

A high-performance mock trading application built with Flutter and Riverpod, featuring real-time simulated market feeds, watchlists, order execution, wallet management, and portfolio tracking.

## Features Implemented

1. **Watchlist**:
   - Create, rename, and delete multiple watchlists.
   - Add stocks via a stock picker containing the 10 NSE stocks (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`).
   - Reorder stocks via drag-and-drop (`ReorderableListView`) with preserved per-symbol live bindings.
   - Remove stocks via swipe-to-delete or the row remove button.
   - Live price updates with visual flash indicators (green for up, red for down).
   - Full persistence across app restarts using `SharedPreferences`.
   - Tap any stock row to open the pre-filled Buy/Sell order ticket.

2. **Live Prices Mimic**:
   - Single source of mock market-data feed (`MarketFeedService`) emitting continuous price ticks and updating the live NIFTY 50 snapshot.
   - Quick screener pills (`All`, `Gainers`, `Losers`) and instant symbol/company search.
   - Configurable tick rate in **Settings & Debug** (1 tps up to 50+ tps stress levels) plus default chart preference (`Line` / `Candles`).
   - Optimized UI rebuilds using Riverpod `.select` family providers so only affected cells update.

3. **Buy/Sell Ticket & Stock Charts**:
   - Interactive **Line Graph** and **Candlestick Chart** with 10-minute (`10m`) intraday candles and labeled X/Y axes (`fl_chart`).
   - Market order execution at current LTP.
   - Exact integer paise arithmetic to prevent floating-point drift.
   - Inline validation against available wallet balance (Buys) and held shares quantity (Sells), blocking zero, negative, and fractional quantities.
   - Order history list with tappable receipt details and `SharedPreferences` persistence.

4. **Holdings & Portfolio**:
   - Portfolio overview showing symbol, quantity, average cost, LTP, current value, and live P&L (₹ and %).
   - Real-time P&L updates as market prices tick.
   - Sorting options (P&L descending/ascending, current value descending/ascending, symbol A-Z).
   - Aggregate summary showing total invested, current value, and total P&L.
   - Persistence of holdings across app restarts.

---

## Getting Started & Run Instructions

Ensure you have Flutter (stable channel) installed.

1. Install dependencies:
   ```bash
   flutter pub get
   ```

2. Run the application:
   ```bash
   flutter run
   ```

3. Run static analysis and tests:
   ```bash
   flutter analyze
   flutter test
   ```

No extra backend setup is required; all market data is generated locally via the mock feed, and state is persisted locally.
