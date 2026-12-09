import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/stock.dart';
import '../services/market_feed_service.dart';
import '../widgets/stock_chart_widget.dart';

final marketFeedServiceProvider = Provider<MarketFeedService>((ref) {
  final service = MarketFeedService();
  ref.onDispose(() => service.dispose());
  return service;
});

class TickRateNotifier extends Notifier<int> {
  @override
  int build() => 2;
  void update(int rate) => state = rate;
}

final tickRateProvider = NotifierProvider<TickRateNotifier, int>(() => TickRateNotifier());

class DefaultChartTypeNotifier extends Notifier<StockChartType> {
  @override
  StockChartType build() => StockChartType.line;
  void update(StockChartType type) => state = type;
}

final defaultChartTypeProvider =
    NotifierProvider<DefaultChartTypeNotifier, StockChartType>(() => DefaultChartTypeNotifier());

final marketQuotesProvider = StreamProvider<Map<String, StockQuote>>((ref) {
  final feedService = ref.watch(marketFeedServiceProvider);
  feedService.setTickRate(ref.read(tickRateProvider));
  ref.listen<int>(tickRateProvider, (_, next) {
    feedService.setTickRate(next);
  });
  return feedService.quotesStream;
});

final stockQuoteProvider = Provider.family<StockQuote, String>((ref, symbol) {
  final quote = ref.watch(
    marketQuotesProvider.select((quotesAsync) => quotesAsync.value?[symbol]),
  );
  if (quote != null) return quote;

  final feedService = ref.read(marketFeedServiceProvider);
  return feedService.currentQuotes[symbol] ??
      StockQuote.initial(
        Stock.availableStocksList.firstWhere(
          (s) => s.symbol == symbol,
          orElse: () => Stock.availableStocksList.first,
        ),
      );
});

class NiftySnapshot {
  final double value;
  final double changePercent;

  const NiftySnapshot({required this.value, required this.changePercent});
}

final niftyIndexProvider = Provider<NiftySnapshot>((ref) {
  const baseIndex = 22450.0;
  double totalPct = 0.0;
  for (final symbol in Stock.availableStocks) {
    totalPct += ref.watch(stockQuoteProvider(symbol).select((q) => q.changePercent));
  }
  final avgPct = totalPct / Stock.availableStocks.length;
  final current = baseIndex * (1.0 + avgPct / 100.0);
  return NiftySnapshot(
    value: double.parse(current.toStringAsFixed(2)),
    changePercent: double.parse(avgPct.toStringAsFixed(2)),
  );
});
