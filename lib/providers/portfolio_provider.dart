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
  static const double initialWalletBalance = 1000000.0;

  late final StorageService _storage;
  final Uuid _uuid = const Uuid();
  bool _hasLocalMutation = false;

  int _toPaise(double amount) => (amount * 100).round();
  double _fromPaise(int paise) => paise / 100.0;

  @override
  PortfolioState build() {
    _storage = ref.read(storageServiceProvider);
    _loadState();
    return PortfolioState(
      walletBalance: initialWalletBalance,
      holdings: [],
      orders: [],
    );
  }

  Future<void> _loadState() async {
    final balance = await _storage.loadWalletBalance();
    final holdings = await _storage.loadHoldings();
    final orders = await _storage.loadOrders();
    if (!ref.mounted || _hasLocalMutation) return;
    state = PortfolioState(
      walletBalance: balance,
      holdings: holdings,
      orders: orders,
    );
  }

  Future<void> _persist() async {
    final currentState = state;
    await _storage.saveWalletBalance(currentState.walletBalance);
    await _storage.saveHoldings(currentState.holdings);
    await _storage.saveOrders(currentState.orders);
  }

  String? validateOrder(String symbol, OrderSide side, int quantity, double ltp) {
    if (quantity <= 0) return 'Quantity must be positive';

    final orderValuePaise = quantity * _toPaise(ltp);
    final walletPaise = _toPaise(state.walletBalance);

    if (side == OrderSide.buy) {
      if (orderValuePaise > walletPaise) {
        return 'Insufficient balance. Required: ₹${_fromPaise(orderValuePaise).toStringAsFixed(2)}, Available: ₹${_fromPaise(walletPaise).toStringAsFixed(2)}';
      }
    } else {
      final holding = state.holdings.where((h) => h.symbol == symbol).firstOrNull;
      if (holding == null || holding.quantity < quantity) {
        return 'Insufficient holdings. Available: ${holding?.quantity ?? 0}';
      }
    }
    return null;
  }

  TradeOrder? placeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required double ltp,
  }) {
    if (quantity <= 0) {
      state = state.copyWith(lastError: 'Quantity must be greater than zero.');
      return null;
    }

    final totalValuePaise = quantity * _toPaise(ltp);
    final walletPaise = _toPaise(state.walletBalance);

    if (side == OrderSide.buy) {
      if (walletPaise < totalValuePaise) {
        state = state.copyWith(
          lastError:
              'Insufficient wallet balance. Required: ₹${_fromPaise(totalValuePaise).toStringAsFixed(2)}, Available: ₹${_fromPaise(walletPaise).toStringAsFixed(2)}',
        );
        return null;
      }

      final newBalance = _fromPaise(walletPaise - totalValuePaise);
      final existingIndex = state.holdings.indexWhere((h) => h.symbol == symbol);
      final updatedHoldings = List<Holding>.from(state.holdings);

      if (existingIndex >= 0) {
        final existing = updatedHoldings[existingIndex];
        final newQty = existing.quantity + quantity;
        final totalCostPaise =
            (existing.quantity * _toPaise(existing.averagePrice)) + totalValuePaise;
        final newAvgPrice = _fromPaise((totalCostPaise / newQty).round());
        updatedHoldings[existingIndex] = Holding(
          symbol: symbol,
          quantity: newQty,
          averagePrice: newAvgPrice,
        );
      } else {
        updatedHoldings.add(Holding(
          symbol: symbol,
          quantity: quantity,
          averagePrice: _fromPaise(_toPaise(ltp)),
        ));
      }

      final newOrder = TradeOrder(
        id: _uuid.v4(),
        symbol: symbol,
        side: OrderSide.buy,
        quantity: quantity,
        price: _fromPaise(_toPaise(ltp)),
        timestamp: DateTime.now(),
      );

      final updatedOrders = [newOrder, ...state.orders];

      _hasLocalMutation = true;
      state = PortfolioState(
        walletBalance: newBalance,
        holdings: updatedHoldings,
        orders: updatedOrders,
        lastError: null,
      );
      ref.read(unseenPortfolioCountProvider.notifier).increment();
      _persist();
      return newOrder;
    } else {
      final existingIndex = state.holdings.indexWhere((h) => h.symbol == symbol);
      if (existingIndex < 0) {
        state = state.copyWith(lastError: 'You do not hold any shares of $symbol.');
        return null;
      }

      final existing = state.holdings[existingIndex];
      if (existing.quantity < quantity) {
        state = state.copyWith(
          lastError:
              'Insufficient holding quantity. Held: ${existing.quantity}, Trying to sell: $quantity',
        );
        return null;
      }

      final newBalance = _fromPaise(walletPaise + totalValuePaise);
      final updatedHoldings = List<Holding>.from(state.holdings);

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
        price: _fromPaise(_toPaise(ltp)),
        timestamp: DateTime.now(),
      );

      final updatedOrders = [newOrder, ...state.orders];

      _hasLocalMutation = true;
      state = PortfolioState(
        walletBalance: newBalance,
        holdings: updatedHoldings,
        orders: updatedOrders,
        lastError: null,
      );
      _persist();
      return newOrder;
    }
  }

  Future<void> resetToDefault() async {
    _hasLocalMutation = true;
    state = PortfolioState(
      walletBalance: initialWalletBalance,
      holdings: [],
      orders: [],
      lastError: null,
    );
    ref.read(unseenPortfolioCountProvider.notifier).clear();
    await _persist();
  }
}

class UnseenPortfolioCountNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state += 1;

  void clear() {
    if (state != 0) state = 0;
  }
}

final unseenPortfolioCountProvider =
    NotifierProvider<UnseenPortfolioCountNotifier, int>(() {
  return UnseenPortfolioCountNotifier();
});

final portfolioProvider = NotifierProvider<PortfolioNotifier, PortfolioState>(() {
  return PortfolioNotifier();
});
