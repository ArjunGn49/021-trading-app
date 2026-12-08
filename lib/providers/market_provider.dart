import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/stock.dart';
import '../services/market_feed_service.dart';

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

final marketQuotesProvider = StreamProvider<Map<String, StockQuote>>((ref) {
  final feedService = ref.watch(marketFeedServiceProvider);
  final tps = ref.watch(tickRateProvider);
  feedService.setTickRate(tps);
  return feedService.quotesStream;
});

final stockQuoteProvider = Provider.family<StockQuote, String>((ref, symbol) {
  final quotesAsync = ref.watch(marketQuotesProvider);
  final feedService = ref.watch(marketFeedServiceProvider);
  
  return quotesAsync.value?[symbol] ??
      feedService.currentQuotes[symbol] ??
      StockQuote.initial(Stock.availableStocksList.firstWhere((s) => s.symbol == symbol, orElse: () => Stock.availableStocksList.first));
});
