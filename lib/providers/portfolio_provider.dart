import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/holding.dart';
import '../models/order.dart';
import '../services/storage_service.dart';

class PortfolioState {
  final double walletBalance;
  final List<Holding> holdings;
  final List<TradeOrder> orders;
  final String? lastError;

  PortfolioState({
    required this.walletBalance,
    required this.holdings,
    required this.orders,
    this.lastError,
  });

  PortfolioState copyWith({
    double? walletBalance,
    List<Holding>? holdings,
    List<TradeOrder>? orders,
    String? lastError,
  }) {
    return PortfolioState(
      walletBalance: walletBalance ?? this.walletBalance,
      holdings: holdings ?? this.holdings,
      orders: orders ?? this.orders,
      lastError: lastError,
    );
  }
}

class PortfolioNotifier extends Notifier<PortfolioState> {
  late final StorageService _storage;
  final Uuid _uuid = const Uuid();

  @override
  PortfolioState build() {
    _storage = ref.read(storageServiceProvider);
    _loadState();
    return PortfolioState(
      walletBalance: 1000000.0,
      holdings: [],
      orders: [],
    );
  }

  Future<void> _loadState() async {
    final balance = await _storage.loadWalletBalance();
    final holdings = await _storage.loadHoldings();
    final orders = await _storage.loadOrders();
    state = PortfolioState(
      walletBalance: balance,
      holdings: holdings,
      orders: orders,
    );
  }

  Future<void> _persist() async {
    await _storage.saveWalletBalance(state.walletBalance);
    await _storage.saveHoldings(state.holdings);
    await _storage.saveOrders(state.orders);
  }

  String? validateOrder(String symbol, OrderSide side, int quantity, double ltp) {
    if (quantity <= 0) return 'Quantity must be positive';
    
    final orderValue = quantity * ltp;
    
    if (side == OrderSide.buy) {
      if (orderValue > state.walletBalance) {
        return 'Insufficient balance. Required: ₹${orderValue.toStringAsFixed(2)}, Available: ₹${state.walletBalance.toStringAsFixed(2)}';
      }
    } else {
      final holding = state.holdings.where((h) => h.symbol == symbol).firstOrNull;
      if (holding == null || holding.quantity < quantity) {
        return 'Insufficient holdings. Available: ${holding?.quantity ?? 0}';
      }
    }
    return null;
  }

  void placeOrder(TradeOrder order) {
    executeOrder(
      symbol: order.symbol,
      side: order.side,
      quantity: order.quantity,
      ltp: order.price,
    );
  }

  bool executeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required double ltp,
  }) {
    if (quantity <= 0) {
      state = state.copyWith(lastError: 'Quantity must be greater than zero.');
      return false;
    }

    final totalValue = double.parse((quantity * ltp).toStringAsFixed(2));

    if (side == OrderSide.buy) {
      if (state.walletBalance < totalValue) {
        state = state.copyWith(lastError: 'Insufficient wallet balance. Required: ₹$totalValue, Available: ₹${state.walletBalance}');
        return false;
      }

      final newBalance = double.parse((state.walletBalance - totalValue).toStringAsFixed(2));
      final existingIndex = state.holdings.indexWhere((h) => h.symbol == symbol);
      List<Holding> updatedHoldings = List.from(state.holdings);

      if (existingIndex >= 0) {
        final existing = updatedHoldings[existingIndex];
        final newQty = existing.quantity + quantity;
        final totalCost = (existing.quantity * existing.averagePrice) + totalValue;
        final newAvgPrice = double.parse((totalCost / newQty).toStringAsFixed(2));
        updatedHoldings[existingIndex] = Holding(
          symbol: symbol,
          quantity: newQty,
          averagePrice: newAvgPrice,
        );
      } else {
        updatedHoldings.add(Holding(
          symbol: symbol,
          quantity: quantity,
          averagePrice: ltp,
        ));
      }

      final newOrder = TradeOrder(
        id: _uuid.v4(),
        symbol: symbol,
        side: OrderSide.buy,
        quantity: quantity,
        price: ltp,
        timestamp: DateTime.now(),
      );

      final updatedOrders = [newOrder, ...state.orders];

      state = PortfolioState(
        walletBalance: newBalance,
        holdings: updatedHoldings,
        orders: updatedOrders,
        lastError: null,
      );
      _persist();
      return true;
    } else if (side == OrderSide.sell) {
      final existingIndex = state.holdings.indexWhere((h) => h.symbol == symbol);
      if (existingIndex < 0) {
        state = state.copyWith(lastError: 'You do not hold any shares of $symbol.');
        return false;
      }

      final existing = state.holdings[existingIndex];
      if (existing.quantity < quantity) {
        state = state.copyWith(lastError: 'Insufficient holding quantity. Held: ${existing.quantity}, Trying to sell: $quantity');
        return false;
      }

      final newBalance = double.parse((state.walletBalance + totalValue).toStringAsFixed(2));
      List<Holding> updatedHoldings = List.from(state.holdings);

      if (existing.quantity == quantity) {
        updatedHoldings.removeAt(existingIndex);
      } else {
        updatedHoldings[existingIndex] = Holding(
          symbol: symbol,
          quantity: existing.quantity - quantity,
          averagePrice: existing.averagePrice,
        );
      }

      final newOrder = TradeOrder(
        id: _uuid.v4(),
        symbol: symbol,
        side: OrderSide.sell,
        quantity: quantity,
        price: ltp,
        timestamp: DateTime.now(),
      );

      final updatedOrders = [newOrder, ...state.orders];

      state = PortfolioState(
        walletBalance: newBalance,
        holdings: updatedHoldings,
        orders: updatedOrders,
        lastError: null,
      );
      _persist();
      return true;
    }

    return false;
  }
}

final portfolioProvider = NotifierProvider<PortfolioNotifier, PortfolioState>(() {
  return PortfolioNotifier();
});
