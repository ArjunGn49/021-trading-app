class Holding {
  final String symbol;
  final int quantity;
  final double averagePrice;

  Holding({
    required this.symbol,
    required this.quantity,
    required this.averagePrice,
  });

  Holding copyWith({
    String? symbol,
    int? quantity,
    double? averagePrice,
  }) {
    return Holding(
      symbol: symbol ?? this.symbol,
      quantity: quantity ?? this.quantity,
      averagePrice: averagePrice ?? this.averagePrice,
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'averagePrice': averagePrice,
      };

  factory Holding.fromJson(Map<String, dynamic> json) => Holding(
        symbol: json['symbol'] as String,
        quantity: (json['quantity'] as num).toInt(),
        averagePrice: (json['averagePrice'] as num).toDouble(),
      );
}
