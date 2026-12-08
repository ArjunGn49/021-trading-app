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

  Future<void> saveWatchlists(List<Watchlist> watchlists) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = watchlists.map((w) => jsonEncode(w.toJson())).toList();
    await prefs.setStringList(_keyWatchlists, jsonList);
  }

  Future<List<Watchlist>> loadWatchlists() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_keyWatchlists);
    if (jsonList == null || jsonList.isEmpty) {
      return [];
    }
    return jsonList.map((j) => Watchlist.fromJson(jsonDecode(j))).toList();
  }

  Future<void> saveHoldings(List<Holding> holdings) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = holdings.map((h) => jsonEncode(h.toJson())).toList();
    await prefs.setStringList(_keyHoldings, jsonList);
  }

  Future<List<Holding>> loadHoldings() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_keyHoldings);
    if (jsonList == null || jsonList.isEmpty) {
      return [];
    }
    return jsonList.map((j) => Holding.fromJson(jsonDecode(j))).toList();
  }

  Future<void> saveOrders(List<TradeOrder> orders) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = orders.map((o) => jsonEncode(o.toJson())).toList();
    await prefs.setStringList(_keyOrders, jsonList);
  }

  Future<List<TradeOrder>> loadOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_keyOrders);
    if (jsonList == null || jsonList.isEmpty) {
      return [];
    }
    return jsonList.map((j) => TradeOrder.fromJson(jsonDecode(j))).toList();
  }

  Future<void> saveWalletBalance(double balance) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyWalletBalance, balance);
  }

  Future<double> loadWalletBalance() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyWalletBalance) ?? 1000000.0;
  }
}
