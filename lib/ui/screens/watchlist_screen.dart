import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/watchlist.dart';
import '../../providers/watchlist_provider.dart';
import '../../models/stock.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/stock_row_widget.dart';
import 'order_ticket_screen.dart';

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
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Row(
          children: [
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  isDense: true,
                  value: _selectedWatchlistId,
                  dropdownColor: Colors.white,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF0F172A)),
                  items: watchlists.map((w) {
                    return DropdownMenuItem(
                      value: w.id,
                      child: Text(
                        w.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.4,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedWatchlistId = val);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${currentWatchlist.symbols.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, size: 24),
            onPressed: () => _showAddStockDialog(context, currentWatchlist.id),
            tooltip: 'Add Stock',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded),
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
          const SizedBox(width: 6),
        ],
      ),
      body: ResponsiveCenter(
        child: currentWatchlist.symbols.isEmpty
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.bookmark_border_rounded, size: 48, color: Color(0xFFCBD5E1)),
                      const SizedBox(height: 12),
                      const Text(
                        'Empty Watchlist. Add some stocks!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () => _showAddStockDialog(context, currentWatchlist.id),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Stocks'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF2563EB),
                          backgroundColor: const Color(0xFFEFF6FF),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : ReorderableListView.builder(
                buildDefaultDragHandles: false,
                itemCount: currentWatchlist.symbols.length,
                onReorderItem: (oldIndex, newIndex) {
                  ref.read(watchlistsProvider.notifier).reorderStocks(currentWatchlist.id, oldIndex, newIndex);
                },
                itemBuilder: (context, index) {
                  final symbol = currentWatchlist.symbols[index];
                  return Dismissible(
                    key: ValueKey('${currentWatchlist.id}_$symbol'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: const Color(0xFFDC2626),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20.0),
                      child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                    ),
                    onDismissed: (_) {
                      ref.read(watchlistsProvider.notifier).removeStock(currentWatchlist.id, symbol);
                    },
                    child: StockRowWidget(
                      key: ValueKey('row_${currentWatchlist.id}_$symbol'),
                      symbol: symbol,
                      showDragHandle: true,
                      dragIndex: index,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OrderTicketScreen(symbol: symbol),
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
      ),
    );
  }

  void _showAddStockDialog(BuildContext context, String watchlistId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) {
        return Consumer(
          builder: (context, ref, _) {
            final watchlists = ref.watch(watchlistsProvider);
            final current = watchlists.firstWhere((w) => w.id == watchlistId);
            final unadded = Stock.availableStocks.where((s) => !current.symbols.contains(s)).toList();

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Add Stock',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: unadded.isEmpty
                        ? const Center(
                            child: Text('All available stocks added!', style: TextStyle(color: Color(0xFF64748B))),
                          )
                        : ListView.separated(
                            itemCount: unadded.length,
                            separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            itemBuilder: (context, index) {
                              final symbol = unadded[index];
                              final stock = Stock.fromSymbol(symbol);
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  symbol,
                                  style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                                ),
                                subtitle: Text(
                                  stock?.name ?? '',
                                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                                ),
                                trailing: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF2563EB)),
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
        title: const Text('New Watchlist', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Watchlist name',
            hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          TextButton(
            onPressed: () {
              final trimmed = controller.text.trim();
              if (trimmed.isNotEmpty) {
                final newId = ref.read(watchlistsProvider.notifier).createWatchlist(trimmed);
                setState(() => _selectedWatchlistId = newId);
                Navigator.pop(context);
              }
            },
            child: const Text('Create', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w600)),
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
        title: const Text('Rename Watchlist', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Watchlist name',
            hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          TextButton(
            onPressed: () {
              final trimmed = controller.text.trim();
              if (trimmed.isNotEmpty) {
                ref.read(watchlistsProvider.notifier).renameWatchlist(watchlist.id, trimmed);
                Navigator.pop(context);
              }
            },
            child: const Text('Save', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
