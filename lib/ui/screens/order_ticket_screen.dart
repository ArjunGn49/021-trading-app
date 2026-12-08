import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../models/order.dart';
import '../../providers/portfolio_provider.dart';
import '../../providers/market_provider.dart';

import 'order_confirmation_screen.dart';

class OrderTicketScreen extends ConsumerStatefulWidget {
  final String symbol;

  const OrderTicketScreen({super.key, required this.symbol});

  @override
  ConsumerState<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends ConsumerState<OrderTicketScreen> {
  final _quantityController = TextEditingController(text: '1');
  OrderSide _side = OrderSide.buy;
  String? _errorText;

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _validateAndSubmit(double ltp) {
    setState(() => _errorText = null);
    
    final qtyText = _quantityController.text;
    final qty = int.tryParse(qtyText);
    
    if (qty == null || qty <= 0) {
      setState(() => _errorText = 'Please enter a valid positive whole quantity.');
      return;
    }

    final notifier = ref.read(portfolioProvider.notifier);
    final validationError = notifier.validateOrder(widget.symbol, _side, qty, ltp);
    
    if (validationError != null) {
      setState(() => _errorText = validationError);
      return;
    }

    // Submit order
    final order = TradeOrder(
      id: const Uuid().v4(),
      symbol: widget.symbol,
      side: _side,
      quantity: qty,
      price: ltp,
      timestamp: DateTime.now(),
    );
    
    notifier.placeOrder(order);
    
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => OrderConfirmationScreen(order: order)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quote = ref.watch(stockQuoteProvider(widget.symbol));
    final portfolioState = ref.watch(portfolioProvider);
    final holding = portfolioState.holdings.where((h) => h.symbol == widget.symbol).firstOrNull;
    
    final ltp = quote.ltp;
    final qty = int.tryParse(_quantityController.text) ?? 0;
    final orderValue = qty * ltp;
    
    return Scaffold(
      appBar: AppBar(title: Text('Order: ${widget.symbol}')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(quote.symbol, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('₹${ltp.toStringAsFixed(2)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    Text(
                      '${quote.change >= 0 ? '+' : ''}${quote.change.toStringAsFixed(2)} (${quote.changePercent.toStringAsFixed(2)}%)',
                      style: TextStyle(color: quote.change >= 0 ? Colors.green : Colors.red, fontSize: 16),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            SegmentedButton<OrderSide>(
              segments: const [
                ButtonSegment(value: OrderSide.buy, label: Text('Buy', style: TextStyle(color: Colors.green))),
                ButtonSegment(value: OrderSide.sell, label: Text('Sell', style: TextStyle(color: Colors.red))),
              ],
              selected: {_side},
              onSelectionChanged: (set) => setState(() => _side = set.first),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantity',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Order Value:', style: TextStyle(fontSize: 16)),
                Text('₹${orderValue.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Wallet Balance:', style: TextStyle(color: Colors.grey[600])),
                Text('₹${portfolioState.walletBalance.toStringAsFixed(2)}', style: TextStyle(color: Colors.grey[600])),
              ],
            ),
            if (holding != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Current Holding:', style: TextStyle(color: Colors.grey[600])),
                  Text('${holding.quantity} qty', style: TextStyle(color: Colors.grey[600])),
                ],
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 16),
              Text(_errorText!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ],
            const Spacer(),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _side == OrderSide.buy ? Colors.green : Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () => _validateAndSubmit(ltp),
              child: Text(
                '${_side == OrderSide.buy ? 'BUY' : 'SELL'} ${qty > 0 ? qty : ''} ${widget.symbol}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
