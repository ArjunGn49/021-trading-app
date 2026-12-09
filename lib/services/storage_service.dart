import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/holding.dart';
import '../models/order.dart';
import '../models/watchlist.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

class StorageService {
  static const String _keyWatchlists = 'tickbook_watchlists';
  static const String _keyHoldings = 'tickbook_holdings';
  static const String _keyOrders = 'tickbook_orders';
  static const String _keyWalletBalance = 'tickbook_wallet_balance';
  static const String _keyTickRate = 'tickbook_tick_rate';
  static const String _keyDefaultChartType = 'tickbook_default_chart_type';

  List<T> _decodeList<T>(
    List<String>? jsonList,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (jsonList == null || jsonList.isEmpty) return [];
    final items = <T>[];
    for (final raw in jsonList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          items.add(fromJson(decoded));
        }
      } catch (_) {
        // Skip corrupted or incompatible entries instead of failing startup.
      }
    }
    return items;
  }

  Future<void> saveWatchlists(List<Watchlist> watchlists) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = watchlists.map((w) => jsonEncode(w.toJson())).toList();
    await prefs.setStringList(_keyWatchlists, jsonList);
  }

  Future<List<Watchlist>> loadWatchlists() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getStringList(_keyWatchlists), Watchlist.fromJson);
  }

  Future<void> clearWatchlists() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyWatchlists);
  }

  Future<void> saveHoldings(List<Holding> holdings) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = holdings.map((h) => jsonEncode(h.toJson())).toList();
    await prefs.setStringList(_keyHoldings, jsonList);
  }

  Future<List<Holding>> loadHoldings() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getStringList(_keyHoldings), Holding.fromJson);
  }

  Future<void> saveOrders(List<TradeOrder> orders) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = orders.map((o) => jsonEncode(o.toJson())).toList();
    await prefs.setStringList(_keyOrders, jsonList);
  }

  Future<List<TradeOrder>> loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getStringList(_keyOrders), TradeOrder.fromJson);
  }

  Future<void> saveWalletBalance(double balance) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyWalletBalance, balance);
  }

  Future<double> loadWalletBalance() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyWalletBalance) ?? 1000000.0;
  }

  Future<void> saveTickRate(int rate) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyTickRate, rate);
  }

  Future<int?> loadTickRate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyTickRate);
  }

  Future<void> saveDefaultChartType(String chartTypeName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDefaultChartType, chartTypeName);
  }

  Future<String?> loadDefaultChartType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyDefaultChartType);
  }
}
