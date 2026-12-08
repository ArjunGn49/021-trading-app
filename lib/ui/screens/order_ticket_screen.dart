import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../models/order.dart';
import '../../models/stock.dart';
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

  void _incrementQty(int delta) {
    final current = int.tryParse(_quantityController.text) ?? 0;
    final next = (current + delta).clamp(1, 100000);
    setState(() {
      _quantityController.text = next.toString();
      _errorText = null;
    });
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
    final isBuy = _side == OrderSide.buy;

    return Scaffold(
      appBar: AppBar(
        title: Text('${isBuy ? 'Buy' : 'Sell'} ${quote.symbol}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        elevation: 0,
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Buy/Sell Toggle Tabs
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E222D),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF2A3447)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _side = OrderSide.buy),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: isBuy ? Colors.green.shade700 : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'BUY',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isBuy ? Colors.white : Colors.grey,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _side = OrderSide.sell),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: !isBuy ? Colors.red.shade700 : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'SELL',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: !isBuy ? Colors.white : Colors.grey,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Stock Header Card
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E222D),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF2A3447)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(quote.symbol, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                              const SizedBox(height: 2),
                              Text(Stock.fromSymbol(quote.symbol)?.name ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('₹${ltp.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(
                                    quote.change >= 0 ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                                    color: quote.change >= 0 ? Colors.greenAccent : Colors.redAccent,
                                    size: 18,
                                  ),
                                  Text(
                                    '${quote.change.abs().toStringAsFixed(2)} (${quote.changePercent.abs().toStringAsFixed(2)}%)',
                                    style: TextStyle(
                                      color: quote.change >= 0 ? Colors.greenAccent : Colors.redAccent,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Quantity Input Section
                    const Text('Quantity', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white70)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFF2A3447)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFF2A3447)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFF2962FF), width: 2),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        filled: true,
                        fillColor: const Color(0xFF1E222D),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    // Quick add buttons (+1, +5, +10, +50)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildQuickAddButton('+1', 1),
                        _buildQuickAddButton('+5', 5),
                        _buildQuickAddButton('+10', 10),
                        _buildQuickAddButton('+50', 50),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Order Summary Card
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E222D),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF2A3447)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Required Amount', style: TextStyle(color: Colors.grey, fontSize: 13)),
                              Text('₹${orderValue.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                            ],
                          ),
                          const Divider(height: 20, color: Color(0xFF2A3447)),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Available Balance', style: TextStyle(color: Colors.grey, fontSize: 12)),
                              Text('₹${portfolioState.walletBalance.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70)),
                            ],
                          ),
                          if (holding != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Available Quantity to Sell', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                Text('${holding.quantity} shares', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (_errorText != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(_errorText!, style: const TextStyle(color: Colors.redAccent, fontSize: 13))),
                          ],
                        ),
                      ),
                    ],

                    const Spacer(),
                    const SizedBox(height: 20),

                    // Bottom Action Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _side == OrderSide.buy ? Colors.green.shade700 : Colors.red.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () => _validateAndSubmit(ltp),
                        child: Text(
                          '${_side == OrderSide.buy ? 'BUY' : 'SELL'} ${qty > 0 ? qty : ''} SHARES',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
    );
  }

  Widget _buildQuickAddButton(String label, int delta) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white70,
        side: const BorderSide(color: Color(0xFF2A3447)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      onPressed: () => _incrementQty(delta),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
    );
  }
}
