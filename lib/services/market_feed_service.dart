import 'dart:async';
import 'dart:math';
import '../models/stock.dart';

class MarketFeedService {
  final Map<String, StockQuote> _quotes = {};
  final _controller = StreamController<Map<String, StockQuote>>.broadcast();
  Timer? _timer;
  int _ticksPerSecond = 2;
  final Random _random = Random();

  MarketFeedService() {
    for (final stock in Stock.availableStocksList) {
      _quotes[stock.symbol] = StockQuote.initial(stock);
    }
    _startFeed();
  }

  Map<String, StockQuote> get currentQuotes => Map.unmodifiable(_quotes);

  Stream<Map<String, StockQuote>> get quotesStream => _controller.stream;

  int get ticksPerSecond => _ticksPerSecond;

  void setTickRate(int tps) {
    final clamped = tps.clamp(1, 100);
    if (_ticksPerSecond == clamped && _timer != null) return;
    _ticksPerSecond = clamped;
    _restartFeed();
  }

  void _startFeed() {
    _timer?.cancel();
    final intervalMs = max(10, 1000 ~/ _ticksPerSecond);
    _timer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      _tick();
    });
  }

  void _restartFeed() {
    _startFeed();
  }

  void _tick() {
    final stocksToUpdate = <String>[];
    final allSymbols = Stock.availableStocksList.map((s) => s.symbol).toList();
    
    int count = _ticksPerSecond > 20 ? 3 : 1;
    if (_ticksPerSecond > 50) count = 4;

    for (int i = 0; i < count; i++) {
      final symbol = allSymbols[_random.nextInt(allSymbols.length)];
      if (!stocksToUpdate.contains(symbol)) {
        stocksToUpdate.add(symbol);
      }
    }

    bool updatedAny = false;
    for (final symbol in stocksToUpdate) {
      final current = _quotes[symbol];
      if (current == null) continue;

      final percentChange = (_random.nextDouble() * 0.8 - 0.395) / 100.0;
      double newLtp = current.ltp * (1.0 + percentChange);
      
      if (newLtp < 10.0) newLtp = 10.0;
      newLtp = double.parse(newLtp.toStringAsFixed(2));

      final direction = newLtp > current.ltp
          ? PriceDirection.up
          : (newLtp < current.ltp ? PriceDirection.down : current.direction);

      if (newLtp != current.ltp) {
        _quotes[symbol] = current.copyWith(
          ltp: newLtp,
          direction: direction,
          lastUpdated: DateTime.now(),
        );
        updatedAny = true;
      }
    }

    if (updatedAny) {
      _controller.add(Map.unmodifiable(_quotes));
    }
  }

  void dispose() {
    _timer?.cancel();
    _controller.close();
  }
}
