import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/order.dart';
import '../../models/stock.dart';
import '../../providers/market_provider.dart';
import '../../providers/portfolio_provider.dart';
import '../../widgets/responsive_layout.dart';
import '../../widgets/stock_chart_widget.dart';
import 'order_confirmation_screen.dart';

class OrderTicketScreen extends ConsumerStatefulWidget {
  final String symbol;
  final OrderSide initialSide;

  const OrderTicketScreen({
    super.key,
    required this.symbol,
    this.initialSide = OrderSide.buy,
  });

  @override
  ConsumerState<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends ConsumerState<OrderTicketScreen> {
  final _quantityController = TextEditingController(text: '1');
  late OrderSide _side;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _side = widget.initialSide;
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _incrementQty(int delta) {
    final current = int.tryParse(_quantityController.text.trim()) ?? 0;
    final next = (current + delta).clamp(1, 100000);
    setState(() {
      _quantityController.text = next.toString();
      _errorText = null;
    });
  }

  void _validateAndSubmit() {
    final qty = int.tryParse(_quantityController.text.trim());
    if (qty == null || qty <= 0) {
      setState(() => _errorText = 'Please enter a valid positive whole quantity.');
      return;
    }

    final latestLtp = ref.read(stockQuoteProvider(widget.symbol)).ltp;
    final notifier = ref.read(portfolioProvider.notifier);
    final validationError = notifier.validateOrder(widget.symbol, _side, qty, latestLtp);
    if (validationError != null) {
      setState(() => _errorText = validationError);
      return;
    }

    final executedOrder = notifier.placeOrder(
      symbol: widget.symbol,
      side: _side,
      quantity: qty,
      ltp: latestLtp,
    );
    if (executedOrder == null) {
      final fallbackError = ref.read(portfolioProvider).lastError;
      if (fallbackError != null) {
        setState(() => _errorText = fallbackError);
      }
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => OrderConfirmationScreen(order: executedOrder)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quote = ref.watch(stockQuoteProvider(widget.symbol));
    final portfolioState = ref.watch(portfolioProvider);
    final holding = portfolioState.holdings.where((h) => h.symbol == widget.symbol).firstOrNull;

    final ltp = quote.ltp;
    final ltpPaise = (ltp * 100).round();
    final walletPaise = (portfolioState.walletBalance * 100).round();
    final maxBuyQty = ltpPaise > 0 ? walletPaise ~/ ltpPaise : 0;

    final parsedQty = int.tryParse(_quantityController.text.trim());
    final qty = (parsedQty != null && parsedQty > 0) ? parsedQty : 0;
    final orderValue = (qty * ltpPaise) / 100.0;
    final isBuy = _side == OrderSide.buy;
    final quoteColor = quote.change >= 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    final activeSideColor = isBuy ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          '${isBuy ? 'Buy' : 'Sell'} ${quote.symbol}',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 640,
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    // Buy / Sell Switcher
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _SideTab(
                              label: 'BUY',
                              isSelected: isBuy,
                              activeColor: const Color(0xFF16A34A),
                              onTap: () => setState(() {
                                _side = OrderSide.buy;
                                _errorText = null;
                              }),
                            ),
                          ),
                          Expanded(
                            child: _SideTab(
                              label: 'SELL',
                              isSelected: !isBuy,
                              activeColor: const Color(0xFFDC2626),
                              onTap: () => setState(() {
                                _side = OrderSide.sell;
                                _errorText = null;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Stock Header & Live LTP
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                quote.symbol,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                Stock.fromSymbol(quote.symbol)?.name ?? '',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₹${ltp.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${quote.change >= 0 ? '+' : '-'}${quote.change.abs().toStringAsFixed(2)} (${quote.change >= 0 ? '+' : '-'}${quote.changePercent.abs().toStringAsFixed(2)}%)',
                              style: TextStyle(
                                color: quoteColor,
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 10m Line & Candlestick Chart
                    StockChartWidget(
                      symbol: widget.symbol,
                      height: MediaQuery.sizeOf(context).height < 620 ? 170 : 205,
                    ),
                    const SizedBox(height: 18),

                    // Quantity Input
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        const Text(
                          'Quantity',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                        ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _buildQuickAddPill('+1', 1),
                            _buildQuickAddPill('+5', 5),
                            _buildQuickAddPill('+10', 10),
                            _buildQuickAddPill('+50', 50),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                      ),
                      onChanged: (value) {
                        final trimmed = value.trim();
                        if (trimmed.isEmpty) {
                          setState(() => _errorText = null);
                          return;
                        }
                        final parsed = int.tryParse(trimmed);
                        setState(() {
                          _errorText = (parsed == null || parsed <= 0)
                              ? 'Please enter a valid positive whole quantity.'
                              : null;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Order Summary Card (only active-side availability shown)
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFECEEF2)),
                      ),
                      child: Column(
                        children: [
                          _SummaryRow(
                            label: 'Order Value',
                            value: '₹${orderValue.toStringAsFixed(2)}',
                            isBold: true,
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: Color(0xFFECEEF2)),
                          ),
                          _SummaryRow(
                            label: isBuy ? 'Available Balance' : 'Available to Sell',
                            value: isBuy
                                ? '₹${portfolioState.walletBalance.toStringAsFixed(2)}'
                                : '${holding?.quantity ?? 0} shares',
                          ),
                          if (isBuy) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(height: 1, color: Color(0xFFECEEF2)),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: maxBuyQty > 0
                                  ? () {
                                      setState(() {
                                        _quantityController.text = maxBuyQty.toString();
                                        _errorText = null;
                                      });
                                    }
                                  : null,
                              child: _SummaryRow(
                                label: 'Max Buyable',
                                value: '$maxBuyQty ${maxBuyQty == 1 ? 'share' : 'shares'}',
                                valueColor: maxBuyQty > 0
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFFDC2626),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (_errorText != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorText!,
                                style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const Spacer(),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: activeSideColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _validateAndSubmit,
                        child: Text(
                          '${isBuy ? 'BUY' : 'SELL'}${qty > 0 ? ' $qty' : ''} SHARES',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAddPill(String label, int delta) {
    return GestureDetector(
      onTap: () => _incrementQty(delta),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: Color(0xFF334155),
          ),
        ),
      ),
    );
  }
}

class _SideTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _SideTab({
    required this.label,
    required this.isSelected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: const Color(0xFF64748B), fontSize: isBold ? 13 : 12),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isBold ? 16 : 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: valueColor ?? (isBold ? const Color(0xFF0F172A) : const Color(0xFF334155)),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
