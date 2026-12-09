import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tickbook/main.dart';
import 'package:tickbook/models/order.dart';
import 'package:tickbook/models/stock.dart';
import 'package:tickbook/providers/market_provider.dart';
import 'package:tickbook/providers/portfolio_provider.dart';
import 'package:tickbook/providers/watchlist_provider.dart';
import 'package:tickbook/services/market_feed_service.dart';
import 'package:tickbook/ui/screens/order_confirmation_screen.dart';
import 'package:tickbook/ui/screens/order_ticket_screen.dart';
import 'package:tickbook/ui/screens/portfolio_screen.dart';
import 'package:tickbook/ui/screens/watchlist_screen.dart';
import 'package:tickbook/widgets/stock_row_widget.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('MarketFeedService initializes 10 required stocks and emits ticks at stress rate (50+ tps)', () async {
    final service = MarketFeedService();
    addTearDown(service.dispose);

    expect(
      service.currentQuotes.keys.toList(),
      containsAll(Stock.availableStocks),
    );
    expect(service.currentQuotes.length, 10);

    service.setTickRate(50);
    expect(service.ticksPerSecond, 50);

    var emissions = 0;
    final sub = service.quotesStream.listen((_) => emissions++);
    addTearDown(sub.cancel);

    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(emissions, greaterThanOrEqualTo(5));
  });

  testWidgets('StockRowWidget flashes green on up tick and red on down tick without affecting siblings', (tester) async {
    final controller = StreamController<Map<String, StockQuote>>.broadcast();
    addTearDown(controller.close);

    final relInitial = StockQuote.initialSymbol('RELIANCE');
    final tcsInitial = StockQuote.initialSymbol('TCS');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketQuotesProvider.overrideWith((ref) => controller.stream),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StockRowWidget(
                  key: const ValueKey('RELIANCE'),
                  symbol: 'RELIANCE',
                  onTap: () {},
                ),
                StockRowWidget(
                  key: const ValueKey('TCS'),
                  symbol: 'TCS',
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    controller.add({'RELIANCE': relInitial, 'TCS': tcsInitial});
    await tester.pump();
    await tester.pump();

    // Up tick on RELIANCE only
    controller.add({
      'RELIANCE': relInitial.copyWith(
        ltp: relInitial.ltp + 25.0,
        direction: PriceDirection.up,
      ),
      'TCS': tcsInitial,
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    var relAnimated = tester.widget<AnimatedContainer>(
      find.descendant(of: find.byKey(const ValueKey('RELIANCE')), matching: find.byType(AnimatedContainer)),
    );
    var tcsAnimated = tester.widget<AnimatedContainer>(
      find.descendant(of: find.byKey(const ValueKey('TCS')), matching: find.byType(AnimatedContainer)),
    );
    expect((relAnimated.decoration as BoxDecoration).color, const Color(0xFF16A34A).withValues(alpha: 0.08));
    expect((tcsAnimated.decoration as BoxDecoration).color, Colors.white);
    expect(find.text('₹${(relInitial.ltp + 25.0).toStringAsFixed(2)}'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));

    // Down tick on RELIANCE
    controller.add({
      'RELIANCE': relInitial.copyWith(
        ltp: relInitial.ltp - 15.0,
        direction: PriceDirection.down,
      ),
      'TCS': tcsInitial,
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    relAnimated = tester.widget<AnimatedContainer>(
      find.descendant(of: find.byKey(const ValueKey('RELIANCE')), matching: find.byType(AnimatedContainer)),
    );
    expect((relAnimated.decoration as BoxDecoration).color, const Color(0xFFDC2626).withValues(alpha: 0.08));

    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('WatchlistScreen shows identical live prices across watchlists and empty state when cleared', (tester) async {
    final controller = StreamController<Map<String, StockQuote>>.broadcast();
    addTearDown(controller.close);

    final relQuote = StockQuote.initialSymbol('RELIANCE').copyWith(
      ltp: 3010.50,
      direction: PriceDirection.up,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketQuotesProvider.overrideWith((ref) => controller.stream),
        ],
        child: const MaterialApp(
          home: WatchlistScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    final container = ProviderScope.containerOf(tester.element(find.byType(WatchlistScreen)));
    final notifier = container.read(watchlistsProvider.notifier);
    final secondId = notifier.createWatchlist('Focus');
    notifier.addStock(secondId, 'RELIANCE');

    controller.add({'RELIANCE': relQuote});
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('₹3010.50'), findsOneWidget);

    // Switch to second watchlist containing RELIANCE -> identical live price
    await tester.tap(find.text('My Watchlist'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Focus').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('₹3010.50'), findsOneWidget);

    // Remove RELIANCE -> empty state shown
    notifier.removeStock(secondId, 'RELIANCE');
    await tester.pump();
    expect(find.text('Empty Watchlist. Add some stocks!'), findsOneWidget);
  });

  testWidgets('OrderTicketScreen updates live LTP/value, validates edge cases inline, and submits valid Buy', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = StreamController<Map<String, StockQuote>>.broadcast();
    addTearDown(controller.close);

    final initialQuote = StockQuote.initialSymbol('INFY').copyWith(
      ltp: 1650.0,
      direction: PriceDirection.same,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketQuotesProvider.overrideWith((ref) => controller.stream),
        ],
        child: const MaterialApp(
          home: OrderTicketScreen(symbol: 'INFY'),
        ),
      ),
    );
    controller.add({'INFY': initialQuote});
    await tester.pump();

    expect(find.text('₹1650.00'), findsAtLeastNWidgets(2));
    // With ₹1,000,000 balance at ₹1650.00/share -> 606 shares buyable
    expect(find.text('Max Buyable'), findsOneWidget);
    expect(find.text('606 shares'), findsOneWidget);

    // Live LTP tick while ticket is open updates price, order value, and max buyable qty
    controller.add({
      'INFY': initialQuote.copyWith(ltp: 1700.25, direction: PriceDirection.up),
    });
    await tester.pump();
    expect(find.text('₹1700.25'), findsAtLeastNWidgets(2));
    // ₹1,000,000 / ₹1700.25 -> 588 shares buyable; tapping Max Buyable fills quantity
    expect(find.text('588 shares'), findsOneWidget);
    await tester.tap(find.text('588 shares'));
    await tester.pump();
    expect(find.text('BUY 588 SHARES'), findsOneWidget);

    // Fractional quantity shows inline error and blocks submit
    await tester.enterText(find.byType(TextField), '1.5');
    await tester.pump();
    expect(find.text('Please enter a valid positive whole quantity.'), findsOneWidget);

    // Zero quantity blocked
    await tester.enterText(find.byType(TextField), '0');
    await tester.pump();
    expect(find.text('Please enter a valid positive whole quantity.'), findsOneWidget);

    // Excessive quantity blocked by balance check
    await tester.enterText(find.byType(TextField), '1000');
    await tester.pump();
    await tester.tap(find.text('BUY 1000 SHARES'));
    await tester.pump();
    expect(find.textContaining('Insufficient balance'), findsOneWidget);

    // Oversell blocked
    await tester.tap(find.text('SELL'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '1');
    await tester.pump();
    await tester.tap(find.text('SELL 1 SHARES'));
    await tester.pump();
    expect(find.textContaining('Insufficient holdings'), findsOneWidget);

    // Valid Buy submits and navigates to OrderConfirmationScreen
    await tester.tap(find.text('BUY'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '2');
    await tester.pump();
    await tester.tap(find.text('BUY 2 SHARES'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OrderConfirmationScreen), findsOneWidget);
    expect(find.text('Buy Order Executed'), findsOneWidget);
    expect(find.text('₹3400.50'), findsWidgets);
  });

  testWidgets('PortfolioScreen updates aggregate P&L, reorders live by P&L, and opens pre-filled ticket', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = StreamController<Map<String, StockQuote>>.broadcast();
    addTearDown(controller.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketQuotesProvider.overrideWith((ref) => controller.stream),
        ],
        child: const MaterialApp(
          home: PortfolioScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    final container = ProviderScope.containerOf(tester.element(find.byType(PortfolioScreen)));
    final notifier = container.read(portfolioProvider.notifier);
    notifier.placeOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 10, ltp: 750.0);
    notifier.placeOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 10, ltp: 450.0);
    await tester.pump();

    final sbinBase = StockQuote.initialSymbol('SBIN');
    final itcBase = StockQuote.initialSymbol('ITC');

    controller.add({
      'SBIN': sbinBase.copyWith(ltp: 760.0, direction: PriceDirection.up), // +100 P&L
      'ITC': itcBase.copyWith(ltp: 440.0, direction: PriceDirection.down), // -100 P&L
    });
    await tester.pump();
    await tester.pump();

    expect(find.text('Holdings (2)'), findsOneWidget);
    // Total invested = 12000.00, current = 7600 + 4400 = 12000.00, P&L = +₹0.00
    expect(find.text('₹12000.00'), findsAtLeastNWidgets(2));
    expect(find.text('+₹0.00 (+0.00%)'), findsOneWidget);

    // SBIN (+100) should appear above ITC (-100)
    final sbinY1 = tester.getTopLeft(find.byKey(const ValueKey('SBIN'))).dy;
    final itcY1 = tester.getTopLeft(find.byKey(const ValueKey('ITC'))).dy;
    expect(sbinY1, lessThan(itcY1));

    // ITC surges to 480 (+300 P&L) and SBIN drops to 740 (-100 P&L) -> ITC moves above SBIN
    controller.add({
      'SBIN': sbinBase.copyWith(ltp: 740.0, direction: PriceDirection.down),
      'ITC': itcBase.copyWith(ltp: 480.0, direction: PriceDirection.up),
    });
    await tester.pump();
    await tester.pump();

    final sbinY2 = tester.getTopLeft(find.byKey(const ValueKey('SBIN'))).dy;
    final itcY2 = tester.getTopLeft(find.byKey(const ValueKey('ITC'))).dy;
    expect(itcY2, lessThan(sbinY2));
    expect(find.text('₹12200.00'), findsOneWidget);
    expect(find.text('+₹200.00 (+1.67%)'), findsOneWidget);

    // Tapping a holding row opens OrderTicketScreen pre-filled with that stock
    await tester.tap(find.byKey(const ValueKey('ITC')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(OrderTicketScreen), findsOneWidget);
    expect(find.text('Buy ITC'), findsOneWidget);
  });

  testWidgets('HomeScreen shows Portfolio badge after buying and clears it when Portfolio tab is opened', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: TickbookApp(showSplash: false),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    // Badge is hidden initially
    var badges = tester.widgetList<Badge>(find.byType(Badge)).toList();
    expect(badges.every((b) => !b.isLabelVisible), isTrue);

    // Open Watchlists -> tap RELIANCE -> buy 1 share -> Done back to HomeScreen
    await tester.tap(find.text('Watchlists'));
    await tester.pump();
    await tester.tap(find.text('RELIANCE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('BUY 1 SHARES'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Buy Order Executed'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Portfolio tab shows badge '1'
    badges = tester.widgetList<Badge>(find.byType(Badge)).toList();
    expect(badges.any((b) => b.isLabelVisible), isTrue);
    expect(find.text('1'), findsOneWidget);

    // Opening Portfolio clears the badge
    await tester.tap(find.text('Portfolio'));
    await tester.pump();

    badges = tester.widgetList<Badge>(find.byType(Badge)).toList();
    expect(badges.every((b) => !b.isLabelVisible), isTrue);
    expect(find.text('Holdings (1)'), findsOneWidget);

    // Selling from Watchlists does not show the Portfolio badge
    await tester.tap(find.text('Watchlists'));
    await tester.pump();
    await tester.tap(find.text('RELIANCE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('SELL'));
    await tester.pump();
    await tester.tap(find.text('SELL 1 SHARES'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Sell Order Executed'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    badges = tester.widgetList<Badge>(find.byType(Badge)).toList();
    expect(badges.every((b) => !b.isLabelVisible), isTrue);
  });
}
