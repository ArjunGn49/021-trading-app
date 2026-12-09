import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/market_provider.dart';
import '../../providers/portfolio_provider.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/stock_avatar.dart';
import 'order_history_screen.dart';
import 'order_ticket_screen.dart';

enum SortOption { pnlDesc, pnlAsc, valueDesc, valueAsc, symbolAsc }

class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  SortOption _sortOption = SortOption.pnlDesc;

  int _toPaise(double amount) => (amount * 100).round();

  String _sortLabel(SortOption option) {
    switch (option) {
      case SortOption.pnlDesc:
        return 'P&L ↓';
      case SortOption.pnlAsc:
        return 'P&L ↑';
      case SortOption.valueDesc:
        return 'Value ↓';
      case SortOption.valueAsc:
        return 'Value ↑';
      case SortOption.symbolAsc:
        return 'Symbol A-Z';
    }
  }

  List<PopupMenuEntry<SortOption>> _buildSortMenuItems() => const [
        PopupMenuItem(value: SortOption.pnlDesc, child: Text('P&L (High to Low)')),
        PopupMenuItem(value: SortOption.pnlAsc, child: Text('P&L (Low to High)')),
        PopupMenuItem(value: SortOption.valueDesc, child: Text('Value (High to Low)')),
        PopupMenuItem(value: SortOption.valueAsc, child: Text('Value (Low to High)')),
        PopupMenuItem(value: SortOption.symbolAsc, child: Text('Symbol (A-Z)')),
      ];

  Widget _buildHoldingsHeader(int count, double horizontalPadding) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 2, horizontalPadding, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'Holdings ($count)',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<SortOption>(
            onSelected: (option) => setState(() => _sortOption = option),
            itemBuilder: (_) => _buildSortMenuItems(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFECEEF2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.swap_vert_rounded, size: 14, color: Color(0xFF64748B)),
                  const SizedBox(width: 4),
                  Text(
                    _sortLabel(_sortOption),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyHoldings() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pie_chart_outline_rounded, size: 52, color: Color(0xFFCBD5E1)),
            SizedBox(height: 12),
            Text(
              'No stocks in your portfolio yet.',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 4),
            Text(
              'Place a buy order from Market or Watchlists to track live P&L.',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final portfolioState = ref.watch(portfolioProvider);
    final holdings = portfolioState.holdings;

    int totalInvestedPaise = 0;
    int currentTotalPaise = 0;

    final enrichedHoldings = holdings.map((h) {
      final quote = ref.watch(stockQuoteProvider(h.symbol));
      final investedPaise = h.quantity * _toPaise(h.averagePrice);
      final currentPaise = h.quantity * _toPaise(quote.ltp);
      final pnlPaise = currentPaise - investedPaise;
      final pnlPercent = investedPaise > 0 ? (pnlPaise / investedPaise) * 100 : 0.0;

      totalInvestedPaise += investedPaise;
      currentTotalPaise += currentPaise;

      return _EnrichedHolding(
        symbol: h.symbol,
        quantity: h.quantity,
        avgPrice: h.averagePrice,
        ltp: quote.ltp,
        currentPaise: currentPaise,
        pnlPaise: pnlPaise,
        currentValue: currentPaise / 100.0,
        pnl: pnlPaise / 100.0,
        pnlPercent: pnlPercent,
      );
    }).toList();

    enrichedHoldings.sort((a, b) {
      int cmp;
      switch (_sortOption) {
        case SortOption.pnlDesc:
          cmp = b.pnlPaise.compareTo(a.pnlPaise);
        case SortOption.pnlAsc:
          cmp = a.pnlPaise.compareTo(b.pnlPaise);
        case SortOption.valueDesc:
          cmp = b.currentPaise.compareTo(a.currentPaise);
        case SortOption.valueAsc:
          cmp = a.currentPaise.compareTo(b.currentPaise);
        case SortOption.symbolAsc:
          cmp = a.symbol.compareTo(b.symbol);
      }
      return cmp != 0 ? cmp : a.symbol.compareTo(b.symbol);
    });

    final totalInvested = totalInvestedPaise / 100.0;
    final currentTotalValue = currentTotalPaise / 100.0;
    final totalPnlPaise = currentTotalPaise - totalInvestedPaise;
    final totalPnl = totalPnlPaise / 100.0;
    final totalPnlPercent = totalInvestedPaise > 0 ? (totalPnlPaise / totalInvestedPaise) * 100 : 0.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Portfolio',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 22, letterSpacing: -0.5),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded, size: 22),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen()));
            },
            tooltip: 'Order History',
          ),
          PopupMenuButton<SortOption>(
            icon: const Icon(Icons.sort_rounded, size: 22),
            tooltip: 'Sort Holdings',
            onSelected: (option) => setState(() => _sortOption = option),
            itemBuilder: (_) => _buildSortMenuItems(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final hPad = ResponsiveLayout.horizontalPadding(width);
          final isTwoPane = width >= 720;

          final summaryCard = _PortfolioSummaryCard(
            currentTotalValue: currentTotalValue,
            totalInvested: totalInvested,
            totalPnl: totalPnl,
            totalPnlPercent: totalPnlPercent,
            isPositive: totalPnlPaise >= 0,
            walletBalance: portfolioState.walletBalance,
          );

          if (isTwoPane) {
            return SizedBox(
              width: double.infinity,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: (width * 0.36).clamp(300.0, 420.0),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(hPad, 8, 12, 20),
                      child: summaryCard,
                    ),
                  ),
                  const VerticalDivider(width: 1, thickness: 1, color: Color(0xFFECEEF2)),
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: _buildHoldingsHeader(enrichedHoldings.length, hPad),
                          ),
                        ),
                        if (enrichedHoldings.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _buildEmptyHoldings(),
                          )
                        else
                          SliverList.separated(
                            itemCount: enrichedHoldings.length,
                            separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            itemBuilder: (context, index) {
                              final holding = enrichedHoldings[index];
                              return _HoldingRow(
                                key: ValueKey(holding.symbol),
                                holding: holding,
                                horizontalPadding: hPad,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => OrderTicketScreen(symbol: holding.symbol),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return SizedBox(
            width: double.infinity,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(hPad, 6, hPad, 14),
                    child: summaryCard,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _buildHoldingsHeader(enrichedHoldings.length, hPad),
                ),
                if (enrichedHoldings.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyHoldings(),
                  )
                else
                  SliverList.separated(
                    itemCount: enrichedHoldings.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) {
                      final holding = enrichedHoldings[index];
                      return _HoldingRow(
                        key: ValueKey(holding.symbol),
                        holding: holding,
                        horizontalPadding: hPad,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OrderTicketScreen(symbol: holding.symbol),
                            ),
                          );
                        },
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PortfolioSummaryCard extends StatelessWidget {
  final double currentTotalValue;
  final double totalInvested;
  final double totalPnl;
  final double totalPnlPercent;
  final bool isPositive;
  final double walletBalance;

  const _PortfolioSummaryCard({
    required this.currentTotalValue,
    required this.totalInvested,
    required this.totalPnl,
    required this.totalPnlPercent,
    required this.isPositive,
    required this.walletBalance,
  });

  @override
  Widget build(BuildContext context) {
    final totalColor = isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Current Value', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  '₹${currentTotalValue.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.5,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: totalColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${totalPnl >= 0 ? '+' : '-'}₹${totalPnl.abs().toStringAsFixed(2)} (${totalPnl >= 0 ? '+' : '-'}${totalPnlPercent.abs().toStringAsFixed(2)}%)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: totalColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFECEEF2)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Invested', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(
                      '₹${totalInvested.toStringAsFixed(2)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Wallet Balance', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(
                      '₹${walletBalance.toStringAsFixed(2)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HoldingRow extends StatelessWidget {
  final _EnrichedHolding holding;
  final double horizontalPadding;
  final VoidCallback onTap;

  const _HoldingRow({
    super.key,
    required this.holding,
    required this.horizontalPadding,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = holding.pnlPaise >= 0;
    final pnlColor = isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 14),
          child: Row(
            children: [
              StockAvatar(symbol: holding.symbol),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          holding.symbol,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            '${holding.quantity} Qty',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Avg ₹${holding.avgPrice.toStringAsFixed(2)} · LTP ₹${holding.ltp.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${holding.currentValue.toStringAsFixed(2)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: Color(0xFF0F172A),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${isPositive ? '+' : '-'}₹${holding.pnl.abs().toStringAsFixed(2)} (${isPositive ? '+' : '-'}${holding.pnlPercent.abs().toStringAsFixed(2)}%)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: pnlColor,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EnrichedHolding {
  final String symbol;
  final int quantity;
  final double avgPrice;
  final double ltp;
  final int currentPaise;
  final int pnlPaise;
  final double currentValue;
  final double pnl;
  final double pnlPercent;

  _EnrichedHolding({
    required this.symbol,
    required this.quantity,
    required this.avgPrice,
    required this.ltp,
    required this.currentPaise,
    required this.pnlPaise,
    required this.currentValue,
    required this.pnl,
    required this.pnlPercent,
  });
}
