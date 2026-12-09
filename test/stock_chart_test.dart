import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tickbook/models/stock.dart';
import 'package:tickbook/providers/market_provider.dart';
import 'package:tickbook/ui/screens/order_ticket_screen.dart';
import 'package:tickbook/ui/screens/stock_detail_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('StockDetailScreen toggles between line graph and candlestick chart with X/Y axes', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: StockDetailScreen(symbol: 'RELIANCE'),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(LineChart), findsOneWidget);
    expect(find.byType(CandlestickChart), findsNothing);
    expect(find.text('10m'), findsOneWidget);
    expect(find.textContaining('₹'), findsWidgets);
    expect(find.textContaining(':'), findsWidgets);

    await tester.tap(find.byIcon(Icons.candlestick_chart_rounded));
    await tester.pump();

    expect(find.byType(CandlestickChart), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);

    await tester.tap(find.byIcon(Icons.show_chart_rounded));
    await tester.pump();

    expect(find.byType(LineChart), findsOneWidget);
    expect(find.byType(CandlestickChart), findsNothing);
  });

  testWidgets('OrderTicketScreen updates active 10m candle and starts a new one after 10 minutes', (tester) async {
    final controller = StreamController<Map<String, StockQuote>>.broadcast();
    addTearDown(controller.close);

    final now = DateTime.now();
    final currentBucket = DateTime(now.year, now.month, now.day, now.hour, (now.minute ~/ 10) * 10);
    final initialQuote = StockQuote(
      symbol: 'TCS',
      name: 'Tata Consultancy Services',
      ltp: 4150.0,
      previousClose: 4150.0,
      change: 0.0,
      changePercent: 0.0,
      direction: PriceDirection.same,
      lastUpdated: currentBucket,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          marketQuotesProvider.overrideWith((ref) => controller.stream),
        ],
        child: const MaterialApp(
          home: OrderTicketScreen(symbol: 'TCS'),
        ),
      ),
    );
    controller.add({'TCS': initialQuote});
    await tester.pump();

    await tester.tap(find.byIcon(Icons.candlestick_chart_rounded));
    await tester.pump();

    var chart = tester.widget<CandlestickChart>(find.byType(CandlestickChart));
    final initialCount = chart.data.candlestickSpots.length;
    expect(initialCount, 20);

    // Tick 4 minutes into the same 10m bucket updates the existing candle in place
    controller.add({
      'TCS': initialQuote.copyWith(
        ltp: 4180.0,
        direction: PriceDirection.up,
        lastUpdated: currentBucket.add(const Duration(minutes: 4)),
      ),
    });
    await tester.pump();

    chart = tester.widget<CandlestickChart>(find.byType(CandlestickChart));
    expect(chart.data.candlestickSpots.length, initialCount);
    expect(chart.data.candlestickSpots.last.close, 4180.0);

    // Tick in the next 10m bucket appends a new candle
    controller.add({
      'TCS': initialQuote.copyWith(
        ltp: 4195.0,
        direction: PriceDirection.up,
        lastUpdated: currentBucket.add(const Duration(minutes: 10)),
      ),
    });
    await tester.pump();

    chart = tester.widget<CandlestickChart>(find.byType(CandlestickChart));
    expect(chart.data.candlestickSpots.length, initialCount + 1);
    expect(chart.data.candlestickSpots.last.open, 4180.0);
    expect(chart.data.candlestickSpots.last.close, 4195.0);
  });
}
