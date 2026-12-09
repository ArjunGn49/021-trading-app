import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/stock.dart';
import '../../providers/market_provider.dart';
import '../../providers/portfolio_provider.dart';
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
      padding: EdgeInsets.fromLTRB(horizontalPadding, 4, horizontalPadding, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Holdings ($count)',
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<SortOption>(
            onSelected: (option) => setState(() => _sortOption = option),
            itemBuilder: (_) => _buildSortMenuItems(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.swap_vert_rounded, size: 15, color: Color(0xFF475569)),
                  const SizedBox(width: 5),
                  Text(
                    _sortLabel(_sortOption),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF334155),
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

  Widget _buildEmptyHoldings(double horizontalPadding) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: const Color(0xFFFAFBFC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFECEEF2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.pie_chart_outline_rounded, size: 32, color: Color(0xFF2563EB)),
              ),
              const SizedBox(height: 14),
              Text(
                'No stocks in your portfolio yet.',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Place a buy order from Market or Watchlists to track live P&L and allocation.',
                style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF64748B)),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHoldingCardsList(
    List<_EnrichedHolding> enrichedHoldings,
    int currentTotalPaise,
    double horizontalPadding,
  ) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 20),
      sliver: SliverList.separated(
        itemCount: enrichedHoldings.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final holding = enrichedHoldings[index];
          final weightPercent =
              currentTotalPaise > 0 ? (holding.currentPaise / currentTotalPaise) * 100 : 0.0;
          return _HoldingCard(
            key: ValueKey(holding.symbol),
            holding: holding,
            weightPercent: weightPercent,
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
        companyName: Stock.fromSymbol(h.symbol)?.name ?? '',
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
        title: Text(
          'Portfolio',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 22, letterSpacing: -0.5),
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
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
              child: _PortfolioSummaryCard(
                currentTotalValue: currentTotalValue,
                totalInvested: totalInvested,
                totalPnl: totalPnl,
                totalPnlPercent: totalPnlPercent,
                isPositive: totalPnlPaise >= 0,
                walletBalance: portfolioState.walletBalance,
                holdings: enrichedHoldings,
                currentTotalPaise: currentTotalPaise,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _buildHoldingsHeader(enrichedHoldings.length, 20),
          ),
          if (enrichedHoldings.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyHoldings(20),
            )
          else
            _buildHoldingCardsList(enrichedHoldings, currentTotalPaise, 20),
        ],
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
  final List<_EnrichedHolding> holdings;
  final int currentTotalPaise;

  const _PortfolioSummaryCard({
    required this.currentTotalValue,
    required this.totalInvested,
    required this.totalPnl,
    required this.totalPnlPercent,
    required this.isPositive,
    required this.walletBalance,
    required this.holdings,
    required this.currentTotalPaise,
  });

  static const _barPalette = [
    Color(0xFF2563EB),
    Color(0xFF16A34A),
    Color(0xFF7C3AED),
    Color(0xFFEA580C),
    Color(0xFF0D9488),
    Color(0xFFDB2777),
  ];

  Color _colorForSymbol(String symbol) {
    final hash = symbol.codeUnits.fold<int>(0, (acc, code) => acc + code);
    return _barPalette[hash % _barPalette.length];
  }

  @override
  Widget build(BuildContext context) {
    final totalColor = isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    final totalAccountValue = currentTotalValue + walletBalance;
    final equityRatio = totalAccountValue > 0 ? (currentTotalValue / totalAccountValue).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF8FAFC)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Current Value',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: const Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${(equityRatio * 100).toStringAsFixed(0)}% Invested',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF475569),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  '₹${currentTotalValue.toStringAsFixed(2)}',
                  style: GoogleFonts.inter(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.7,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: totalColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        size: 14,
                        color: totalColor,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          '${totalPnl >= 0 ? '+' : '-'}₹${totalPnl.abs().toStringAsFixed(2)} (${totalPnl >= 0 ? '+' : '-'}${totalPnlPercent.abs().toStringAsFixed(2)}%)',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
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
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Invested', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11)),
                    const SizedBox(height: 3),
                    Text(
                      '₹${totalInvested.toStringAsFixed(2)}',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 28, color: const Color(0xFFECEEF2)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Wallet Balance', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 11)),
                    const SizedBox(height: 3),
                    Text(
                      '₹${walletBalance.toStringAsFixed(2)}',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (holdings.isNotEmpty && currentTotalPaise > 0) ...[
            const SizedBox(height: 16),
            Text(
              'Allocation',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF64748B),
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 7,
                child: Row(
                  children: holdings
                      .where((h) => h.currentPaise > 0)
                      .map(
                        (h) => Expanded(
                          flex: h.currentPaise,
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 0.5),
                            color: _colorForSymbol(h.symbol),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: holdings.take(4).map((h) {
                final pct = (h.currentPaise / currentTotalPaise) * 100;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: _colorForSymbol(h.symbol),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${h.symbol} ${pct.toStringAsFixed(0)}%',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF475569),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _HoldingCard extends StatelessWidget {
  final _EnrichedHolding holding;
  final double weightPercent;
  final VoidCallback onTap;

  const _HoldingCard({
    super.key,
    required this.holding,
    required this.weightPercent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = holding.pnlPaise >= 0;
    final pnlColor = isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    return RepaintBoundary(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFECEEF2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    StockAvatar(symbol: holding.symbol, size: 40),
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
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${holding.quantity} Qty',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF475569),
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (holding.companyName.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              holding.companyName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF64748B)),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹${holding.currentValue.toStringAsFixed(2)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: const Color(0xFF0F172A),
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: pnlColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${isPositive ? '+' : '-'}₹${holding.pnl.abs().toStringAsFixed(2)} (${isPositive ? '+' : '-'}${holding.pnlPercent.abs().toStringAsFixed(2)}%)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                color: pnlColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Avg ₹${holding.avgPrice.toStringAsFixed(2)} · LTP ₹${holding.ltp.toStringAsFixed(2)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: const Color(0xFF64748B),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${weightPercent.toStringAsFixed(1)}% weight',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF94A3B8),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFFCBD5E1)),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EnrichedHolding {
  final String symbol;
  final String companyName;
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
    required this.companyName,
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
