import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tickbook/main.dart';
import 'package:tickbook/models/order.dart';
import 'package:tickbook/providers/market_provider.dart';
import 'package:tickbook/providers/portfolio_provider.dart';
import 'package:tickbook/providers/watchlist_provider.dart';
import 'package:tickbook/services/storage_service.dart';
import 'package:tickbook/ui/screens/home_screen.dart';
import 'package:tickbook/ui/screens/splash_screen.dart';
import 'package:tickbook/widgets/stock_chart_widget.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'TickbookApp navigates across all 4 tabs and opens ticket from watchlist',
    (WidgetTester tester) async {
      await tester.pumpWidget(const ProviderScope(child: TickbookApp(showSplash: false)));
      await tester.pump();

      // Market tab is shown initially
      expect(find.text('Tickbook'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);

      // Navigate to Watchlists tab
      await tester.tap(find.text('Watchlists'));
      await tester.pump();
      expect(find.text('My Watchlist'), findsOneWidget);

      // Tapping a watchlist row opens OrderTicketScreen directly
      await tester.tap(find.text('RELIANCE'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Buy RELIANCE'), findsOneWidget);

      // Close OrderTicketScreen via AppBar back button
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Navigate to Portfolio tab
      await tester.tap(find.text('Portfolio'));
      await tester.pump();
      expect(find.text('No stocks in your portfolio yet.'), findsOneWidget);

      // Navigate to Orders tab
      await tester.tap(find.text('Orders'));
      await tester.pump();
      expect(find.text('No orders yet.'), findsOneWidget);
    },
  );

  test('PortfolioNotifier validates and executes buy/sell orders with exact paise math', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(portfolioProvider.notifier);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Reject zero/negative quantity
    expect(
      notifier.validateOrder('RELIANCE', OrderSide.buy, 0, 2950.0),
      isNotNull,
    );
    expect(
      notifier.validateOrder('RELIANCE', OrderSide.buy, -2, 2950.0),
      isNotNull,
    );

    // Reject insufficient balance
    expect(
      notifier.validateOrder('RELIANCE', OrderSide.buy, 1000, 2950.0),
      isNotNull,
    );

    // Execute valid buy
    final buyOrder = notifier.placeOrder(
      symbol: 'RELIANCE',
      side: OrderSide.buy,
      quantity: 2,
      ltp: 2950.25,
    );
    expect(buyOrder, isNotNull);

    var state = container.read(portfolioProvider);
    expect(state.walletBalance, 994099.50);
    expect(state.holdings.length, 1);
    expect(state.holdings.first.quantity, 2);
    expect(state.holdings.first.averagePrice, 2950.25);

    // Reject selling more than held
    expect(
      notifier.validateOrder('RELIANCE', OrderSide.sell, 3, 3000.0),
      isNotNull,
    );

    // Execute full sell removes holding
    final sellOrder = notifier.placeOrder(
      symbol: 'RELIANCE',
      side: OrderSide.sell,
      quantity: 2,
      ltp: 3000.0,
    );
    expect(sellOrder, isNotNull);

    state = container.read(portfolioProvider);
    expect(state.holdings, isEmpty);
    expect(state.walletBalance, 1000099.50);
    expect(state.orders.length, 2);
  });

  test('PortfolioNotifier averages buy price, preserves avg price on partial sell, and persists across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final container1 = ProviderContainer();
    final notifier1 = container1.read(portfolioProvider.notifier);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Buy 2 @ 1000.00, then 2 @ 1200.00 -> avg 1100.00, qty 4
    expect(
      notifier1.placeOrder(
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: 2,
        ltp: 1000.0,
      ),
      isNotNull,
    );
    expect(
      notifier1.placeOrder(
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: 2,
        ltp: 1200.0,
      ),
      isNotNull,
    );
    // Partial sell 1 @ 1300.00 -> qty 3, avg still 1100.00
    expect(
      notifier1.placeOrder(
        symbol: 'TCS',
        side: OrderSide.sell,
        quantity: 1,
        ltp: 1300.0,
      ),
      isNotNull,
    );

    await Future<void>.delayed(const Duration(milliseconds: 50));
    container1.dispose();

    // Simulate app restart with a fresh ProviderContainer
    final container2 = ProviderContainer();
    addTearDown(container2.dispose);
    container2.read(portfolioProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final restored = container2.read(portfolioProvider);
    expect(restored.walletBalance, 996900.0);
    expect(restored.holdings.length, 1);
    expect(restored.holdings.first.symbol, 'TCS');
    expect(restored.holdings.first.quantity, 3);
    expect(restored.holdings.first.averagePrice, 1100.0);
    expect(restored.orders.length, 3);
  });

  test('WatchlistNotifier supports create, rename, add, reorder, remove, delete, and persists across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final container1 = ProviderContainer();
    final notifier1 = container1.read(watchlistsProvider.notifier);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final initialId = container1.read(watchlistsProvider).first.id;
    notifier1.reorderStocks(initialId, 0, 2); // RELIANCE moved to index 2
    notifier1.removeStock(initialId, 'TCS');
    notifier1.addStock(initialId, 'INFY');

    final secondId = notifier1.createWatchlist('Tech Picks');
    notifier1.renameWatchlist(secondId, 'IT Stocks');
    notifier1.addStock(secondId, 'TCS');
    notifier1.addStock(secondId, 'INFY');

    await Future<void>.delayed(const Duration(milliseconds: 50));
    container1.dispose();

    // Simulate app restart
    final container2 = ProviderContainer();
    addTearDown(container2.dispose);
    container2.read(watchlistsProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final restored = container2.read(watchlistsProvider);
    expect(restored.length, 2);
    expect(restored[0].symbols, ['HDFCBANK', 'RELIANCE', 'INFY']);
    expect(restored[1].name, 'IT Stocks');
    expect(restored[1].symbols, ['TCS', 'INFY']);

    // Delete second watchlist
    container2
        .read(watchlistsProvider.notifier)
        .deleteWatchlist(restored[1].id);
    expect(container2.read(watchlistsProvider).length, 1);
  });

  test('StorageService skips corrupted JSON entries without crashing startup', () async {
    SharedPreferences.setMockInitialValues({
      'tickbook_holdings': [
        'not-valid-json',
        '{"symbol":"RELIANCE","quantity":5,"averagePrice":2900.0}',
      ],
      'tickbook_orders': ['{broken'],
    });

    final storage = StorageService();
    final holdings = await storage.loadHoldings();
    final orders = await storage.loadOrders();

    expect(holdings.length, 1);
    expect(holdings.first.symbol, 'RELIANCE');
    expect(holdings.first.quantity, 5);
    expect(orders, isEmpty);
  });

  test('WatchlistNotifier guards early mutations and resetToDefault keeps settings intact', () async {
    SharedPreferences.setMockInitialValues({});
    final container1 = ProviderContainer();

    // Update settings and mutate watchlist immediately before async load completes
    container1.read(tickRateProvider.notifier).update(25);
    container1.read(defaultChartTypeProvider.notifier).update(StockChartType.candlestick);
    final watchlistId = container1.read(watchlistsProvider.notifier).createWatchlist('Early List');

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(container1.read(watchlistsProvider).any((w) => w.id == watchlistId), isTrue);

    // Resetting watchlists preserves settings
    await container1.read(watchlistsProvider.notifier).resetToDefault();
    container1.dispose();

    final container2 = ProviderContainer();
    addTearDown(container2.dispose);
    container2.read(tickRateProvider);
    container2.read(defaultChartTypeProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(container2.read(tickRateProvider), 25);
    expect(container2.read(defaultChartTypeProvider), StockChartType.candlestick);
  });

  testWidgets('TickbookApp displays animated SplashScreen with app name and transitions to HomeScreen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TickbookApp()));
    await tester.pump();

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Tickbook'), findsOneWidget);
    expect(find.text('Live Market Simulator'), findsOneWidget);

    // Advance past intro (850ms) + hold (550ms) + route transition (450ms)
    await tester.pump(const Duration(milliseconds: 1450));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
  });
}
