import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/watchlist.dart';
import '../../providers/watchlist_provider.dart';
import '../../models/stock.dart';
import '../../widgets/stock_row_widget.dart';
import 'stock_detail_screen.dart';

class WatchlistScreen extends ConsumerStatefulWidget {
  const WatchlistScreen({super.key});

  @override
  ConsumerState<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends ConsumerState<WatchlistScreen> {
  String? _selectedWatchlistId;

  @override
  Widget build(BuildContext context) {
    final watchlists = ref.watch(watchlistsProvider);
    
    if (watchlists.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    
    if (_selectedWatchlistId == null || !watchlists.any((w) => w.id == _selectedWatchlistId)) {
      _selectedWatchlistId = watchlists.first.id;
    }

    final currentWatchlist = watchlists.firstWhere((w) => w.id == _selectedWatchlistId);

    return Scaffold(
      appBar: AppBar(
        title: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _selectedWatchlistId,
            dropdownColor: const Color(0xFF1E222D),
            items: watchlists.map((w) {
              return DropdownMenuItem(
                value: w.id,
                child: Text(w.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedWatchlistId = val);
              }
            },
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddStockDialog(context, currentWatchlist.id),
            tooltip: 'Add Stock',
          ),
          PopupMenuButton<String>(
            onSelected: (action) {
              if (action == 'new') {
                _showCreateWatchlistDialog(context);
              } else if (action == 'rename') {
                _showRenameWatchlistDialog(context, currentWatchlist);
              } else if (action == 'delete') {
                ref.read(watchlistsProvider.notifier).deleteWatchlist(currentWatchlist.id);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'new', child: Text('New Watchlist')),
              const PopupMenuItem(value: 'rename', child: Text('Rename Watchlist')),
              if (watchlists.length > 1)
                const PopupMenuItem(value: 'delete', child: Text('Delete Watchlist')),
            ],
          ),
        ],
      ),
      body: currentWatchlist.symbols.isEmpty
          ? const Center(child: Text('Empty Watchlist. Add some stocks!', style: TextStyle(color: Colors.grey)))
          : ReorderableListView.builder(
              itemCount: currentWatchlist.symbols.length,
              onReorderItem: (oldIndex, newIndex) {
                ref.read(watchlistsProvider.notifier).reorderStocks(currentWatchlist.id, oldIndex, newIndex);
              },
              itemBuilder: (context, index) {
                final symbol = currentWatchlist.symbols[index];
                return Dismissible(
                  key: ValueKey(symbol),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16.0),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) {
                    ref.read(watchlistsProvider.notifier).removeStock(currentWatchlist.id, symbol);
                  },
                  child: StockRowWidget(
                    key: ValueKey(symbol),
                    symbol: symbol,
                    showDragHandle: true,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StockDetailScreen(symbol: symbol),
                        ),
                      );
                    },
                    onDelete: () {
                      ref.read(watchlistsProvider.notifier).removeStock(currentWatchlist.id, symbol);
                    },
                  ),
                );
              },
            ),
    );
  }

  void _showAddStockDialog(BuildContext context, String watchlistId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E222D),
      builder: (context) {
        return Consumer(
          builder: (context, ref, _) {
            final watchlists = ref.watch(watchlistsProvider);
            final current = watchlists.firstWhere((w) => w.id == watchlistId);
            final unadded = Stock.availableStocks.where((s) => !current.symbols.contains(s)).toList();
            
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Add Stock to Watchlist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 12),
                  Expanded(
                    child: unadded.isEmpty
                        ? const Center(child: Text('All available stocks added!', style: TextStyle(color: Colors.grey)))
                        : ListView.builder(
                            itemCount: unadded.length,
                            itemBuilder: (context, index) {
                              final symbol = unadded[index];
                              final stock = Stock.fromSymbol(symbol);
                              return ListTile(
                                title: Text(symbol, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                subtitle: Text(stock?.name ?? '', style: const TextStyle(color: Colors.grey)),
                                trailing: const Icon(Icons.add_circle_outline, color: Color(0xFF2962FF)),
                                onTap: () {
                                  ref.read(watchlistsProvider.notifier).addStock(watchlistId, symbol);
                                  Navigator.pop(context);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showCreateWatchlistDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E222D),
        title: const Text('New Watchlist', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'Watchlist Name', hintStyle: TextStyle(color: Colors.grey)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                ref.read(watchlistsProvider.notifier).createWatchlist(controller.text);
                Navigator.pop(context);
              }
            },
            child: const Text('Create', style: TextStyle(color: Color(0xFF2962FF))),
          ),
        ],
      ),
    );
  }

  void _showRenameWatchlistDialog(BuildContext context, Watchlist watchlist) {
    final controller = TextEditingController(text: watchlist.name);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E222D),
        title: const Text('Rename Watchlist', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'Watchlist Name', hintStyle: TextStyle(color: Colors.grey)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey))),
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                ref.read(watchlistsProvider.notifier).renameWatchlist(watchlist.id, controller.text);
                Navigator.pop(context);
              }
            },
            child: const Text('Save', style: TextStyle(color: Color(0xFF2962FF))),
          ),
        ],
      ),
    );
  }
}
