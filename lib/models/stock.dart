enum PriceDirection { same, up, down }

class Stock {
  final String symbol;
  final String name;
  final double basePrice;
  final String domain;

  const Stock({
    required this.symbol,
    required this.name,
    required this.basePrice,
    required this.domain,
  });

  static const List<String> availableStocks = [
    'RELIANCE',
    'TCS',
    'INFY',
    'HDFCBANK',
    'ICICIBANK',
    'SBIN',
    'ITC',
    'LT',
    'BHARTIARTL',
    'AXISBANK',
  ];

  static const List<Stock> availableStocksList = [
    Stock(symbol: 'RELIANCE', name: 'Reliance Industries', basePrice: 2950.0, domain: 'ril.com'),
    Stock(symbol: 'TCS', name: 'Tata Consultancy Services', basePrice: 4150.0, domain: 'tcs.com'),
    Stock(symbol: 'INFY', name: 'Infosys Ltd', basePrice: 1650.0, domain: 'infosys.com'),
    Stock(symbol: 'HDFCBANK', name: 'HDFC Bank Ltd', basePrice: 1450.0, domain: 'hdfcbank.com'),
    Stock(symbol: 'ICICIBANK', name: 'ICICI Bank Ltd', basePrice: 1050.0, domain: 'icicibank.com'),
    Stock(symbol: 'SBIN', name: 'State Bank of India', basePrice: 750.0, domain: 'sbi.co.in'),
    Stock(symbol: 'ITC', name: 'ITC Ltd', basePrice: 450.0, domain: 'itcportal.com'),
    Stock(symbol: 'LT', name: 'Larsen & Toubro', basePrice: 3450.0, domain: 'larsentoubro.com'),
    Stock(symbol: 'BHARTIARTL', name: 'Bharti Airtel', basePrice: 1200.0, domain: 'airtel.in'),
    Stock(symbol: 'AXISBANK', name: 'Axis Bank Ltd', basePrice: 1100.0, domain: 'axisbank.com'),
  ];

  static Stock? fromSymbol(String symbol) {
    try {
      return availableStocksList.firstWhere((s) => s.symbol == symbol);
    } catch (_) {
      return null;
    }
  }
}

class StockQuote {
  final String symbol;
  final String name;
  final double ltp;
  final double previousClose;
  final double change;
  final double changePercent;
  final PriceDirection direction;
  final DateTime lastUpdated;

  StockQuote({
    required this.symbol,
    required this.name,
    required this.ltp,
    required this.previousClose,
    required this.change,
    required this.changePercent,
    required this.direction,
    required this.lastUpdated,
  });

  factory StockQuote.initial(Stock stock) {
    return StockQuote(
      symbol: stock.symbol,
      name: stock.name,
      ltp: stock.basePrice,
      previousClose: stock.basePrice,
      change: 0.0,
      changePercent: 0.0,
      direction: PriceDirection.same,
      lastUpdated: DateTime.now(),
    );
  }

  factory StockQuote.initialSymbol(String symbol) {
    final stock = Stock.fromSymbol(symbol) ??
        Stock(symbol: symbol, name: symbol, basePrice: 1000.0, domain: '');
    return StockQuote.initial(stock);
  }

  StockQuote copyWith({
    double? ltp,
    PriceDirection? direction,
    DateTime? lastUpdated,
  }) {
    final newLtp = ltp ?? this.ltp;
    final chg = newLtp - previousClose;
    final chgPct = previousClose > 0 ? (chg / previousClose) * 100 : 0.0;
    return StockQuote(
      symbol: symbol,
      name: name,
      ltp: newLtp,
      previousClose: previousClose,
      change: double.parse(chg.toStringAsFixed(2)),
      changePercent: double.parse(chgPct.toStringAsFixed(2)),
      direction: direction ?? this.direction,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
