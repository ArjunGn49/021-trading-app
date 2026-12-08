import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/portfolio_provider.dart';
import '../../models/order.dart';

class OrderHistoryScreen extends ConsumerWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(portfolioProvider).orders;
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm:ss');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order History'),
      ),
      body: orders.isEmpty
          ? const Center(child: Text('No orders yet.'))
          : ListView.separated(
              itemCount: orders.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final order = orders[index];
                final isBuy = order.side == OrderSide.buy;
                final totalValue = order.quantity * order.price;

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isBuy ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
                    foregroundColor: isBuy ? Colors.green : Colors.red,
                    child: Icon(isBuy ? Icons.arrow_downward : Icons.arrow_upward),
                  ),
                  title: Text(
                    '${isBuy ? 'BUY' : 'SELL'} ${order.symbol}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(dateFormat.format(order.timestamp)),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${order.quantity} @ ₹${order.price.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '₹${totalValue.toStringAsFixed(2)}',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
