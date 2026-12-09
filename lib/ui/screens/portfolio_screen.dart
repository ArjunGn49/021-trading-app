import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/stock.dart';
import '../../providers/portfolio_provider.dart';
import '../../providers/market_provider.dart';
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
    final totalColor = totalPnlPaise >= 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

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
            onSelected: (option) => setState(() => _sortOption = option),
            itemBuilder: (context) => const [
              PopupMenuItem(value: SortOption.pnlDesc, child: Text('P&L (High to Low)')),
              PopupMenuItem(value: SortOption.pnlAsc, child: Text('P&L (Low to High)')),
              PopupMenuItem(value: SortOption.valueDesc, child: Text('Value (High to Low)')),
              PopupMenuItem(value: SortOption.valueAsc, child: Text('Value (Low to High)')),
              PopupMenuItem(value: SortOption.symbolAsc, child: Text('Symbol (A-Z)')),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          // Minimal Portfolio Summary Card
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
            child: Container(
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Invested', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                          const SizedBox(height: 2),
                          Text(
                            '₹${totalInvested.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Wallet Balance', style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                          const SizedBox(height: 2),
                          Text(
                            '₹${portfolioState.walletBalance.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Holdings (${enrichedHoldings.length})',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                ),
                Text(
                  _sortLabel(_sortOption),
                  style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          ),
          Expanded(
            child: enrichedHoldings.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.pie_chart_outline_rounded, size: 52, color: Color(0xFFCBD5E1)),
                        SizedBox(height: 12),
                        Text('No stocks in your portfolio yet.', style: TextStyle(fontSize: 14, color: Color(0xFF64748B))),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: enrichedHoldings.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) {
                      final h = enrichedHoldings[index];
                      final isPositive = h.pnl >= 0;
                      final pnlColor = isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
                      return InkWell(
                        key: ValueKey(h.symbol),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => OrderTicketScreen(symbol: h.symbol),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFECEEF2)),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: Image.network(
                                    'https://logo.clearbit.com/${Stock.fromSymbol(h.symbol)?.domain ?? ''}',
                                    fit: BoxFit.contain,
                                    errorBuilder: (context, error, stackTrace) => Center(
                                      child: Text(
                                        h.symbol[0],
                                        style: const TextStyle(
                                          color: Color(0xFF334155),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      h.symbol,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${h.quantity} Qty · Avg ₹${h.avgPrice.toStringAsFixed(2)} · LTP ₹${h.ltp.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '₹${h.currentValue.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      color: Color(0xFF0F172A),
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${isPositive ? '+' : '-'}₹${h.pnl.abs().toStringAsFixed(2)} (${isPositive ? '+' : '-'}${h.pnlPercent.abs().toStringAsFixed(2)}%)',
                                    style: TextStyle(
                                      color: pnlColor,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 12,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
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
