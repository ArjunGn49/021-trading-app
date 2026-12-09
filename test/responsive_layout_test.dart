import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tickbook/main.dart';
import 'package:tickbook/models/order.dart';
import 'package:tickbook/providers/portfolio_provider.dart';
import 'package:tickbook/ui/screens/order_confirmation_screen.dart';
import 'package:tickbook/ui/screens/order_ticket_screen.dart';
import 'package:tickbook/ui/screens/settings_debug_screen.dart';
import 'package:tickbook/ui/screens/stock_detail_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Compact 320x568 viewport with 1.5x text scale renders all tabs and screens without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 568),
          textScaler: TextScaler.linear(1.5),
        ),
        child: const ProviderScope(child: TickbookApp(showSplash: false)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);

    // Watchlists tab
    await tester.tap(find.text('Watchlists'));
    await tester.pump();
    expect(find.text('My Watchlist'), findsOneWidget);

    // Open OrderTicketScreen and verify buy/sell & quick-add pills render cleanly
    await tester.tap(find.text('RELIANCE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(OrderTicketScreen), findsOneWidget);

    // Scroll to button on compact 320x568 + 1.5x text scale and buy 1 share -> OrderConfirmationScreen
    final buyButton = find.text('BUY 1 SHARES');
    await tester.ensureVisible(buyButton);
    await tester.pump();
    await tester.tap(buyButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(OrderConfirmationScreen), findsOneWidget);

    final doneButton = find.text('Done');
    await tester.ensureVisible(doneButton);
    await tester.pump();
    await tester.tap(doneButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Portfolio (now with 1 holding) & Orders tabs
    await tester.tap(find.text('Portfolio'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('RELIANCE'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Holdings (1)'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);

    await tester.tap(find.text('Orders'));
    await tester.pump();
    expect(find.text('RELIANCE'), findsOneWidget);

    // StockDetailScreen & SettingsDebugScreen directly under 320x568 + 1.5x scale
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 568),
          textScaler: TextScaler.linear(1.5),
        ),
        child: const ProviderScope(
          child: MaterialApp(home: StockDetailScreen(symbol: 'RELIANCE')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Buy'), findsOneWidget);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 568),
          textScaler: TextScaler.linear(1.5),
        ),
        child: const ProviderScope(
          child: MaterialApp(home: SettingsDebugScreen()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Default Chart'), findsOneWidget);
  });

  testWidgets('Landscape 844x390 viewport renders detail, ticket, confirmation, and portfolio without overflow', (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // StockDetailScreen in landscape
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: StockDetailScreen(symbol: 'TCS')),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('TCS'), findsOneWidget);
    expect(find.text('Buy'), findsOneWidget);

    // OrderConfirmationScreen in landscape
    final sampleOrder = TradeOrder(
      id: 'ord-1',
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 3,
      price: 3900.0,
      timestamp: DateTime(2026, 12, 9, 12, 0),
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: OrderConfirmationScreen(order: sampleOrder)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Buy Order Executed'), findsOneWidget);

    // HomeScreen + Portfolio in landscape (uses NavigationRail because width >= 600)
    await tester.pumpWidget(const ProviderScope(child: TickbookApp(showSplash: false)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(NavigationRail), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(find.byType(NavigationRail)));
    container.read(portfolioProvider.notifier).placeOrder(
          symbol: 'INFY',
          side: OrderSide.buy,
          quantity: 2,
          ltp: 1650.0,
        );
    await tester.pump();

    await tester.tap(find.text('Portfolio'));
    await tester.pump();
    expect(find.text('Holdings (1)'), findsOneWidget);
  });

  testWidgets('Tablet 1024x768 viewport fills full width with NavigationRail, grid, and two-pane layouts', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ProviderScope(child: TickbookApp(showSplash: false)));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(SliverGrid), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);

    // Market body spans the full available width past NavigationRail (> 720px)
    final marketBox = tester.getSize(find.byType(CustomScrollView));
    expect(marketBox.width, greaterThan(850));

    // Open StockDetailScreen in two-pane mode
    await tester.tap(find.text('RELIANCE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(StockDetailScreen), findsOneWidget);

    // Navigate to two-pane OrderTicketScreen and execute buy
    await tester.tap(find.text('Buy'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(OrderTicketScreen), findsOneWidget);

    await tester.tap(find.text('BUY 1 SHARES'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(OrderConfirmationScreen), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('Watchlists'));
    await tester.pump();
    expect(find.text('My Watchlist'), findsOneWidget);

    await tester.tap(find.text('Portfolio'));
    await tester.pump();
    expect(find.text('Holdings (1)'), findsOneWidget);

    await tester.tap(find.text('Orders'));
    await tester.pump();
    expect(find.byType(GridView), findsOneWidget);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsDebugScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Default Chart'), findsOneWidget);
  });
}
