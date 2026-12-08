import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';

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

  @override
  Widget build(BuildContext context) {
    final portfolioState = ref.watch(portfolioProvider);
    final holdings = portfolioState.holdings;
    
    double totalInvested = 0;
    double currentTotalValue = 0;
    
    final enrichedHoldings = holdings.map((h) {
      final quote = ref.watch(stockQuoteProvider(h.symbol));
      final invested = h.quantity * h.averagePrice;
      final current = h.quantity * quote.ltp;
      final pnl = current - invested;
      final pnlPercent = invested > 0 ? (pnl / invested) * 100 : 0.0;
      
      totalInvested += invested;
      currentTotalValue += current;
      
      return _EnrichedHolding(
        symbol: h.symbol,
        quantity: h.quantity,
        avgPrice: h.averagePrice,
        ltp: quote.ltp,
        currentValue: current,
        pnl: pnl,
        pnlPercent: pnlPercent,
      );
    }).toList();
    
    enrichedHoldings.sort((a, b) {
      switch (_sortOption) {
        case SortOption.pnlDesc:
          return b.pnl.compareTo(a.pnl);
        case SortOption.pnlAsc:
          return a.pnl.compareTo(b.pnl);
        case SortOption.valueDesc:
          return b.currentValue.compareTo(a.currentValue);
        case SortOption.valueAsc:
          return a.currentValue.compareTo(b.currentValue);
        case SortOption.symbolAsc:
          return a.symbol.compareTo(b.symbol);
      }
    });

    final totalPnl = currentTotalValue - totalInvested;
    final totalPnlPercent = totalInvested > 0 ? (totalPnl / totalInvested) * 100 : 0.0;
    final totalColor = totalPnl >= 0 ? const Color(0xFF00B386) : Colors.red.shade700;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Portfolio', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen()));
            },
            tooltip: 'Order History',
          ),
          PopupMenuButton<SortOption>(
            icon: const Icon(Icons.sort_rounded),
            onSelected: (option) => setState(() => _sortOption = option),
            itemBuilder: (context) => const [
              PopupMenuItem(value: SortOption.pnlDesc, child: Text('P&L (High to Low)')),
              PopupMenuItem(value: SortOption.pnlAsc, child: Text('P&L (Low to High)')),
              PopupMenuItem(value: SortOption.valueDesc, child: Text('Value (High to Low)')),
              PopupMenuItem(value: SortOption.valueAsc, child: Text('Value (Low to High)')),
              PopupMenuItem(value: SortOption.symbolAsc, child: Text('Symbol (A-Z)')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Current Value', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('₹${currentTotalValue.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Total Returns (P&L)', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                totalPnl >= 0 ? Icons.arrow_upward : Icons.arrow_downward,
                                color: totalColor,
                                size: 14,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '₹${totalPnl.abs().toStringAsFixed(2)} (${totalPnlPercent.abs().toStringAsFixed(2)}%)',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: totalColor),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Invested', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                          const SizedBox(height: 2),
                          Text('₹${totalInvested.toStringAsFixed(2)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Wallet Balance', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                          const SizedBox(height: 2),
                          Text('₹${portfolioState.walletBalance.toStringAsFixed(2)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Holdings (${enrichedHoldings.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
            ),
          ),
          Expanded(
            child: enrichedHoldings.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.pie_chart_outline_rounded, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text('No stocks in your portfolio yet.', style: TextStyle(fontSize: 15, color: Colors.grey.shade500)),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: enrichedHoldings.length,
                    separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade100),
                    itemBuilder: (context, index) {
                      final h = enrichedHoldings[index];
                      final isPositive = h.pnl >= 0;
                      final pnlColor = isPositive ? const Color(0xFF00B386) : Colors.red.shade700;
                      return InkWell(
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => OrderTicketScreen(symbol: h.symbol)
                          ));
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: CachedNetworkImage(
                                    imageUrl: 'https://logo.clearbit.com/${Stock.fromSymbol(h.symbol)?.domain ?? ''}',
                                    fit: BoxFit.contain,
                                    placeholder: (context, url) => Center(
                                      child: Text(
                                        h.symbol[0],
                                        style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                    ),
                                    errorWidget: (context, url, error) => Center(
                                      child: Text(
                                        h.symbol[0],
                                        style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(h.symbol, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)),
                                    const SizedBox(height: 2),
                                    Text('${h.quantity} Qty • Avg. ₹${h.avgPrice.toStringAsFixed(2)}', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('₹${h.currentValue.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: pnlColor.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      '${isPositive ? '+' : ''}₹${h.pnl.toStringAsFixed(2)} (${isPositive ? '+' : ''}${h.pnlPercent.toStringAsFixed(2)}%)',
                                      style: TextStyle(color: pnlColor, fontWeight: FontWeight.w600, fontSize: 11),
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
  final double currentValue;
  final double pnl;
  final double pnlPercent;

  _EnrichedHolding({
    required this.symbol,
    required this.quantity,
    required this.avgPrice,
    required this.ltp,
    required this.currentValue,
    required this.pnl,
    required this.pnlPercent,
  });
}
