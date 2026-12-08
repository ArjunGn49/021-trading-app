import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/stock.dart';
import '../../providers/market_provider.dart';
import '../../widgets/stock_row_widget.dart';
import 'order_ticket_screen.dart';

class MarketOverviewScreen extends ConsumerWidget {
  const MarketOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickRate = ref.watch(tickRateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Markets'),
        actions: [
          Row(
            children: [
              const Text('Ticks/sec: ', style: TextStyle(fontSize: 12)),
              Text('$tickRate', style: const TextStyle(fontWeight: FontWeight.bold)),
              Slider(
                value: tickRate.toDouble(),
                min: 1,
                max: 60,
                divisions: 59,
                onChanged: (val) {
                  ref.read(tickRateProvider.notifier).update(val.toInt());
                },
              ),
            ],
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: Stock.availableStocks.length,
        itemBuilder: (context, index) {
          final symbol = Stock.availableStocks[index];
          return StockRowWidget(
            key: ValueKey(symbol),
            symbol: symbol,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => OrderTicketScreen(symbol: symbol),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
