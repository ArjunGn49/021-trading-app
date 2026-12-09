import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/stock.dart';
import '../../providers/market_provider.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/stock_row_widget.dart';
import 'stock_detail_screen.dart';
import 'settings_debug_screen.dart';

enum _MarketFilter { all, gainers, losers }

class MarketOverviewScreen extends ConsumerStatefulWidget {
  const MarketOverviewScreen({super.key});

  @override
  ConsumerState<MarketOverviewScreen> createState() => _MarketOverviewScreenState();
}

class _MarketOverviewScreenState extends ConsumerState<MarketOverviewScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  _MarketFilter _filter = _MarketFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredStocks = Stock.availableStocks.where((symbol) {
      final name = Stock.fromSymbol(symbol)?.name ?? '';
      final matchesQuery = symbol.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          name.toLowerCase().contains(_searchQuery.toLowerCase());
      if (!matchesQuery) return false;
      if (_filter == _MarketFilter.all) return true;
      final quote = ref.watch(stockQuoteProvider(symbol));
      return _filter == _MarketFilter.gainers ? quote.change >= 0 : quote.change < 0;
    }).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 26),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Tickbook',
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 21, letterSpacing: -0.5),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded, size: 22),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsDebugScreen()));
            },
            tooltip: 'Settings & Debug',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(
            child: _NiftyHeaderStrip(),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchController,
                    style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search stocks...',
                      hintStyle: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 14),
                      prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF94A3B8), size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF94A3B8)),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: const Color(0xFFF4F6F8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterPill('All', _MarketFilter.all),
                        const SizedBox(width: 8),
                        _buildFilterPill('Gainers', _MarketFilter.gainers),
                        const SizedBox(width: 8),
                        _buildFilterPill('Losers', _MarketFilter.losers),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (filteredStocks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('No matching stocks', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 14)),
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: filteredStocks.length,
              itemBuilder: (context, index) {
                final symbol = filteredStocks[index];
                return StockRowWidget(
                  key: ValueKey(symbol),
                  symbol: symbol,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StockDetailScreen(symbol: symbol),
                      ),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildFilterPill(String label, _MarketFilter filter) {
    final isSelected = _filter == filter;
    return GestureDetector(
      onTap: () => setState(() => _filter = filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFF4F6F8),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

class _NiftyHeaderStrip extends ConsumerWidget {
  const _NiftyHeaderStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nifty = ref.watch(niftyIndexProvider);
    final niftyPositive = nifty.changePercent >= 0;
    final niftyColor = niftyPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFECEEF2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle),
                ),
                const SizedBox(width: 7),
                Text(
                  'Live NSE',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF334155),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'NIFTY 50  ${nifty.value.toStringAsFixed(2)} (${niftyPositive ? '+' : ''}${nifty.changePercent.toStringAsFixed(2)}%)',
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: niftyColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
