# Tickbook - Trading App Flutter Assignment

A high-performance mock trading application built with Flutter and Riverpod, featuring real-time simulated market feeds, watchlists, order execution, wallet management, and portfolio tracking.

## Features Implemented

1. **Watchlist**:
   - Create, rename, and delete multiple watchlists.
   - Add stocks via a stock picker containing the 10 required Indian stocks (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`).
   - Reorder stocks via drag-and-drop (`ReorderableListView`).
   - Remove stocks via swipe-to-delete or remove button.
   - Live price updates with visual flash indicators (green for up, red for down).
   - Full persistence across app restarts using `SharedPreferences`.
   - Tap any stock row to open the pre-filled Buy/Sell order ticket.

2. **Live Prices Mimic**:
   - Single source of mock market-data feed (`MarketFeedService`) emitting continuous price ticks.
   - Configurable tick rate (from 1 tick/sec up to stress-test levels like 50+ ticks/sec).
   - Optimized UI rebuilds using Riverpod family providers so only affected cells update.

3. **Buy/Sell Ticket**:
   - Market order execution at current LTP.
   - Comprehensive validation against available wallet balance (for Buys) and held shares quantity (for Sells).
   - Order value calculation (`quantity × LTP`).
   - Wallet balance deduction/addition, holdings update (moving average cost basis calculation), and order history persistence.

4. **Holdings & Portfolio**:
   - Portfolio overview showing symbol, quantity, average cost, LTP, current value, and P&L (₹ and %).
   - Real-time P&L updates as market prices tick.
   - Multiple sorting options (by P&L, current value, symbol).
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

No extra backend setup is required; all market data is generated locally via the mock feed, and state is persisted locally.
