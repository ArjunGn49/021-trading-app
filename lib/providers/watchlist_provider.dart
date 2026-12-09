import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/watchlist.dart';
import '../services/storage_service.dart';

final watchlistsProvider = NotifierProvider<WatchlistNotifier, List<Watchlist>>(() {
  return WatchlistNotifier();
});

class WatchlistNotifier extends Notifier<List<Watchlist>> {
  final _uuid = const Uuid();
  late final StorageService _storage;
  bool _hasLocalMutation = false;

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
    if (!ref.mounted || _hasLocalMutation) return;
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
    final currentState = state;
    await _storage.saveWatchlists(currentState);
  }

  String createWatchlist(String name) {
    _hasLocalMutation = true;
    final trimmed = name.trim();
    final newWatchlist = Watchlist(
      id: _uuid.v4(),
      name: trimmed.isEmpty ? 'Watchlist ${state.length + 1}' : trimmed,
      symbols: [],
    );
    state = [...state, newWatchlist];
    _persist();
    return newWatchlist.id;
  }

  void renameWatchlist(String id, String newName) {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    _hasLocalMutation = true;
    state = state.map((w) {
      if (w.id == id) {
        return w.copyWith(name: trimmed);
      }
      return w;
    }).toList();
    _persist();
  }

  void deleteWatchlist(String id) {
    _hasLocalMutation = true;
    state = state.where((w) => w.id != id).toList();
    if (state.isEmpty) {
      createWatchlist('My Watchlist');
    } else {
      _persist();
    }
  }

  void addStock(String listId, String symbol) {
    _hasLocalMutation = true;
    state = state.map((w) {
      if (w.id == listId && !w.symbols.contains(symbol)) {
        return w.copyWith(symbols: [...w.symbols, symbol]);
      }
      return w;
    }).toList();
    _persist();
  }

  void removeStock(String listId, String symbol) {
    _hasLocalMutation = true;
    state = state.map((w) {
      if (w.id == listId) {
        return w.copyWith(symbols: w.symbols.where((s) => s != symbol).toList());
      }
      return w;
    }).toList();
    _persist();
  }

  void reorderStocks(String listId, int oldIndex, int newIndex, {bool adjustForRemoval = false}) {
    _hasLocalMutation = true;
    state = state.map((w) {
      if (w.id == listId) {
        final symbols = List<String>.from(w.symbols);
        var actualNewIndex = newIndex;
        if (adjustForRemoval && oldIndex < newIndex) {
          actualNewIndex -= 1;
        }
        final item = symbols.removeAt(oldIndex);
        symbols.insert(actualNewIndex.clamp(0, symbols.length), item);
        return w.copyWith(symbols: symbols);
      }
      return w;
    }).toList();
    _persist();
  }

  Future<void> resetToDefault() async {
    _hasLocalMutation = true;
    await _storage.clearWatchlists();
    if (!ref.mounted) return;
    state = [
      Watchlist(
        id: _uuid.v4(),
        name: 'My Watchlist',
        symbols: ['RELIANCE', 'TCS', 'HDFCBANK'],
      )
    ];
    await _persist();
  }
}
