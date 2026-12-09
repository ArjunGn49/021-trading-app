import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/order.dart';
import '../../models/stock.dart';
import '../../providers/market_provider.dart';
import '../../providers/watchlist_provider.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/stock_chart_widget.dart';
import 'order_ticket_screen.dart';

class StockDetailScreen extends ConsumerWidget {
  final String symbol;

  const StockDetailScreen({super.key, required this.symbol});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(stockQuoteProvider(symbol));
    final watchlists = ref.watch(watchlistsProvider);
    final stock = Stock.fromSymbol(symbol);
    final isPositive = quote.change >= 0;
    final chartColor = isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    final primaryWatchlist = watchlists.isNotEmpty ? watchlists.first : null;
    final isInPrimary = primaryWatchlist?.symbols.contains(symbol) ?? false;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    quote.symbol,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'NSE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
            Text(
              stock?.name ?? '',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          if (primaryWatchlist != null)
            IconButton(
              icon: Icon(
                isInPrimary ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                color: isInPrimary ? const Color(0xFF2563EB) : const Color(0xFF64748B),
              ),
              tooltip: isInPrimary ? 'Remove from ${primaryWatchlist.name}' : 'Add to ${primaryWatchlist.name}',
              onPressed: () {
                final notifier = ref.read(watchlistsProvider.notifier);
                if (isInPrimary) {
                  notifier.removeStock(primaryWatchlist.id, symbol);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Removed $symbol from ${primaryWatchlist.name}')),
                  );
                } else {
                  notifier.addStock(primaryWatchlist.id, symbol);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Added $symbol to ${primaryWatchlist.name}')),
                  );
                }
              },
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final hPad = ResponsiveLayout.horizontalPadding(width);
            final isTwoPane = width >= 760;
            final isCompactHeight = constraints.maxHeight < 460;

            final priceHeader = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '₹${quote.ltp.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.8,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: chartColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${isPositive ? '+' : ''}₹${quote.change.toStringAsFixed(2)} (${isPositive ? '+' : ''}${quote.changePercent.toStringAsFixed(2)}%)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: chartColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Text(
                      'Prev Close ₹${quote.previousClose.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            );

            final actionButtons = Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderTicketScreen(
                            symbol: symbol,
                            initialSide: OrderSide.buy,
                          ),
                        ),
                      );
                    },
                    child: const Text('Buy', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OrderTicketScreen(
                            symbol: symbol,
                            initialSide: OrderSide.sell,
                          ),
                        ),
                      );
                    },
                    child: const Text('Sell', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            );

            if (isTwoPane) {
              return SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: StockChartWidget(symbol: symbol),
                      ),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: (width * 0.34).clamp(270.0, 360.0),
                        child: CustomScrollView(
                          slivers: [
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: const Color(0xFFECEEF2)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    priceHeader,
                                    const Spacer(),
                                    const SizedBox(height: 20),
                                    actionButtons,
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (isCompactHeight) {
              return SizedBox(
                width: double.infinity,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      priceHeader,
                      const SizedBox(height: 16),
                      StockChartWidget(symbol: symbol, height: 220),
                      const SizedBox(height: 16),
                      actionButtons,
                    ],
                  ),
                ),
              );
            }

            return SizedBox(
              width: double.infinity,
              child: Padding(
                padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    priceHeader,
                    const SizedBox(height: 20),
                    Expanded(
                      child: StockChartWidget(symbol: symbol),
                    ),
                    const SizedBox(height: 20),
                    actionButtons,
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
