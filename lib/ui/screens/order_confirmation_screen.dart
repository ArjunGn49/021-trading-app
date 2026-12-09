import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/order.dart';
import '../../widgets/responsive_layout.dart';

class OrderConfirmationScreen extends StatelessWidget {
  final TradeOrder order;
  final bool allowBack;

  const OrderConfirmationScreen({
    super.key,
    required this.order,
    this.allowBack = false,
  });

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final totalValue = ((order.quantity * (order.price * 100).round()) / 100.0);
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm:ss');
    final accentColor = isBuy ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    final statusHeader = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_rounded,
            color: accentColor,
            size: 44,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '${isBuy ? 'Buy' : 'Sell'} Order Executed',
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
            letterSpacing: -0.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        const Text(
          'Market order executed at live price',
          style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
          textAlign: TextAlign.center,
        ),
      ],
    );

    final detailsCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildDetailRow('Symbol', '${order.symbol} · NSE'),
          const Divider(height: 24, color: Color(0xFFECEEF2)),
          _buildDetailRow('Type', isBuy ? 'BUY' : 'SELL', valueColor: accentColor),
          const Divider(height: 24, color: Color(0xFFECEEF2)),
          _buildDetailRow('Quantity', '${order.quantity} shares'),
          const Divider(height: 24, color: Color(0xFFECEEF2)),
          _buildDetailRow('Execution Price', '₹${order.price.toStringAsFixed(2)}'),
          const Divider(height: 24, color: Color(0xFFECEEF2)),
          _buildDetailRow('Total Amount', '₹${totalValue.toStringAsFixed(2)}'),
          const Divider(height: 24, color: Color(0xFFECEEF2)),
          _buildDetailRow('Timestamp', dateFormat.format(order.timestamp)),
        ],
      ),
    );

    final actionButton = SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0F172A),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 15),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: () {
          if (allowBack) {
            Navigator.pop(context);
          } else {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        },
        child: Text(
          allowBack ? 'Close' : 'Done',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        titleSpacing: allowBack ? 0 : 20,
        title: Text(
          allowBack ? 'Order Details' : 'Order Status',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        automaticallyImplyLeading: allowBack,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final hPad = ResponsiveLayout.horizontalPadding(width);
            final isTwoPane = width >= 720;

            if (isTwoPane) {
              return SizedBox(
                width: double.infinity,
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.all(hPad),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 4,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  statusHeader,
                                  const SizedBox(height: 28),
                                  actionButton,
                                ],
                              ),
                            ),
                            const SizedBox(width: 28),
                            Expanded(
                              flex: 5,
                              child: detailsCard,
                            ),
                          ],
                        ),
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
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.all(hPad),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Spacer(),
                          statusHeader,
                          const SizedBox(height: 28),
                          detailsCard,
                          const Spacer(),
                          const SizedBox(height: 20),
                          actionButton,
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: valueColor ?? const Color(0xFF0F172A),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
