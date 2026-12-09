import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/market_provider.dart';
import '../../providers/portfolio_provider.dart';
import '../../providers/watchlist_provider.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/stock_chart_widget.dart';

class SettingsDebugScreen extends ConsumerWidget {
  const SettingsDebugScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickRate = ref.watch(tickRateProvider);
    final defaultChartType = ref.watch(defaultChartTypeProvider);
    final portfolio = ref.watch(portfolioProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        titleSpacing: 0,
        title: Text('Settings & Debug', style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: Builder(
        builder: (context) {

          final accountSection = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionHeader('Account'),
              _buildMinimalCard(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text('Wallet Balance', style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 14)),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        '₹${portfolio.walletBalance.toStringAsFixed(2)}',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: const Color(0xFF0F172A),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final preferencesSection = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionHeader('Preferences'),
              _buildMinimalCard(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Text('Default Chart', style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.w600, fontSize: 14)),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildChartPrefPill(
                              ref,
                              label: 'Line',
                              icon: Icons.show_chart_rounded,
                              type: StockChartType.line,
                              current: defaultChartType,
                            ),
                            _buildChartPrefPill(
                              ref,
                              label: 'Candles',
                              icon: Icons.candlestick_chart_rounded,
                              type: StockChartType.candlestick,
                              current: defaultChartType,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final feedSection = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionHeader('Mock Market Feed'),
              _buildMinimalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text('Feed Status', style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 14)),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Text('Live', style: GoogleFonts.inter(color: const Color(0xFF16A34A), fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 24, color: Color(0xFFECEEF2)),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text('Tick Rate', style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.w600, fontSize: 14)),
                        Text(
                          '$tickRate ticks/sec',
                          style: GoogleFonts.inter(color: const Color(0xFF2563EB), fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      value: tickRate.toDouble(),
                      min: 1,
                      max: 60,
                      divisions: 59,
                      activeColor: const Color(0xFF2563EB),
                      onChanged: (val) {
                        ref.read(tickRateProvider.notifier).update(val.toInt());
                      },
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: _buildModeButton(ref, '1 tps', 1, tickRate)),
                        const SizedBox(width: 8),
                        Expanded(child: _buildModeButton(ref, '5 tps', 5, tickRate)),
                        const SizedBox(width: 8),
                        Expanded(child: _buildModeButton(ref, '50 tps', 50, tickRate)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );

          final dataSection = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionHeader('Data'),
              _buildMinimalCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Reset Demo Data', style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(
                      'Clear saved watchlists, holdings, orders, and reset wallet balance.',
                      style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFECACA)),
                        backgroundColor: const Color(0xFFFEF2F2),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: Text('Reset Demo Data?', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 18)),
                            content: Text(
                              'This will clear all watchlists, portfolio holdings, and order history.',
                              style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 14),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: Text('Cancel', style: GoogleFonts.inter(color: const Color(0xFF64748B))),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await ref.read(watchlistsProvider.notifier).resetToDefault();
                                  await ref.read(portfolioProvider.notifier).resetToDefault();
                                  if (dialogContext.mounted) {
                                    Navigator.pop(dialogContext);
                                  }
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Demo data reset')),
                                    );
                                  }
                                },
                                child: Text('Reset', style: GoogleFonts.inter(color: const Color(0xFFDC2626), fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        );
                      },
                      child: Text('Reset Demo Data', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ],
          );

          final aboutSection = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSectionHeader('About'),
              _buildMinimalCard(
                child: Row(
                  children: [
                    const AppLogo(size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tickbook', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: const Color(0xFF0F172A))),
                          const SizedBox(height: 2),
                          Text('v1.0.0 · Flutter & Riverpod', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          return ListView(
            padding: const EdgeInsets.all(20.0),
            children: [
              accountSection,
              const SizedBox(height: 24),
              preferencesSection,
              const SizedBox(height: 24),
              feedSection,
              const SizedBox(height: 24),
              dataSection,
              const SizedBox(height: 24),
              aboutSection,
            ],
          );
        },
      ),
    );
  }

  Widget _buildChartPrefPill(
    WidgetRef ref, {
    required String label,
    required IconData icon,
    required StockChartType type,
    required StockChartType current,
  }) {
    final isSelected = type == current;
    return GestureDetector(
      onTap: () => ref.read(defaultChartTypeProvider.notifier).update(type),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B)),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMinimalCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECEEF2)),
      ),
      child: child,
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 2.0),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF64748B),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildModeButton(WidgetRef ref, String label, int targetRate, int currentRate) {
    final isSelected = currentRate == targetRate;
    return GestureDetector(
      onTap: () => ref.read(tickRateProvider.notifier).update(targetRate),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : const Color(0xFF475569),
            ),
          ),
        ),
      ),
    );
  }
}
