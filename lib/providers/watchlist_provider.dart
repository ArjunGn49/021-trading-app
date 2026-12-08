import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/watchlist.dart';
import '../services/storage_service.dart';

final watchlistsProvider = NotifierProvider<WatchlistNotifier, List<Watchlist>>(() {
  return WatchlistNotifier();
});

class WatchlistNotifier extends Notifier<List<Watchlist>> {
  final _uuid = const Uuid();
  late final StorageService _storage;

  @override
  List<Watchlist> build() {
    _storage = ref.read(storageServiceProvider);
    _loadState();
    return [
      Watchlist(
        id: _uuid.v4(),
        name: 'My Watchlist',
        symbols: ['RELIANCE', 'TCS', 'HDFCBANK'],
      )
    ];
  }

  Future<void> _loadState() async {
    final watchlists = await _storage.loadWatchlists();
    if (watchlists.isNotEmpty) {
      state = watchlists;
    } else {
      final defaultWatchlist = Watchlist(
        id: _uuid.v4(),
        name: 'My Watchlist',
        symbols: ['RELIANCE', 'TCS', 'HDFCBANK'],
      );
      state = [defaultWatchlist];
      await _persist();
    }
  }

  Future<void> _persist() async {
    await _storage.saveWatchlists(state);
  }

  void createWatchlist(String name) {
    final newWatchlist = Watchlist(
      id: _uuid.v4(),
      name: name,
      symbols: [],
    );
    state = [...state, newWatchlist];
    _persist();
  }

  void renameWatchlist(String id, String newName) {
    state = state.map((w) {
      if (w.id == id) {
        return w.copyWith(name: newName);
      }
      return w;
    }).toList();
    _persist();
  }

  void deleteWatchlist(String id) {
    state = state.where((w) => w.id != id).toList();
    if (state.isEmpty) {
      createWatchlist('My Watchlist');
    } else {
      _persist();
    }
  }

  void addStock(String listId, String symbol) {
    state = state.map((w) {
      if (w.id == listId && !w.symbols.contains(symbol)) {
        return w.copyWith(symbols: [...w.symbols, symbol]);
      }
      return w;
    }).toList();
    _persist();
  }

  void removeStock(String listId, String symbol) {
    state = state.map((w) {
      if (w.id == listId) {
        return w.copyWith(symbols: w.symbols.where((s) => s != symbol).toList());
      }
      return w;
    }).toList();
    _persist();
  }

  void reorderStocks(String listId, int oldIndex, int newIndex) {
    state = state.map((w) {
      if (w.id == listId) {
        final symbols = List<String>.from(w.symbols);
        var actualNewIndex = newIndex;
        if (oldIndex < newIndex) {
          actualNewIndex -= 1;
        }
        final item = symbols.removeAt(oldIndex);
        symbols.insert(actualNewIndex, item);
        return w.copyWith(symbols: symbols);
      }
      return w;
    }).toList();
    _persist();
  }

  Future<void> resetToDefault() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    state = [
      Watchlist(
        id: _uuid.v4(),
        name: 'My Watchlist',
        symbols: ['RELIANCE', 'TCS', 'HDFCBANK'],
      )
    ];
  }
}
