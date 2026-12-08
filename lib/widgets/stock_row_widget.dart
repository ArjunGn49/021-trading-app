import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/stock.dart';
import '../providers/market_provider.dart';

class StockRowWidget extends ConsumerStatefulWidget {
  final String symbol;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final bool showDragHandle;

  const StockRowWidget({
    super.key,
    required this.symbol,
    required this.onTap,
    this.onDelete,
    this.showDragHandle = false,
  });

  @override
  ConsumerState<StockRowWidget> createState() => _StockRowWidgetState();
}

class _StockRowWidgetState extends ConsumerState<StockRowWidget>
    with SingleTickerProviderStateMixin {
  Color? _flashColor;
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _triggerFlash(PriceDirection direction) {
    if (direction == PriceDirection.same) return;
    final color = direction == PriceDirection.up
        ? const Color(0xFF00B386).withValues(alpha: 0.15)
        : Colors.red.withValues(alpha: 0.15);

    setState(() {
      _flashColor = color;
    });

    _animController.forward(from: 0.0).then((_) {
      if (mounted) {
        setState(() {
          _flashColor = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final quote = ref.watch(stockQuoteProvider(widget.symbol));

    ref.listen(stockQuoteProvider(widget.symbol), (previous, next) {
      if (previous != null && previous.ltp != next.ltp) {
        _triggerFlash(next.direction);
      }
    });

    final isPositive = quote.change >= 0;
    final changeColor = isPositive
        ? const Color(0xFF00B386) // Groww Green
        : const Color(0xFFD32F2F);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      color: _flashColor ?? Colors.white,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade100, width: 1),
              ),
            ),
            child: Row(
              children: [
                if (widget.showDragHandle) ...[
                  const Icon(Icons.drag_handle, color: Colors.grey, size: 20),
                  const SizedBox(width: 8),
                ],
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
                      imageUrl: 'https://logo.clearbit.com/${Stock.fromSymbol(quote.symbol)?.domain ?? ''}',
                      fit: BoxFit.contain,
                      placeholder: (context, url) => Center(
                        child: Text(
                          quote.symbol[0],
                          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      errorWidget: (context, url, error) => Center(
                        child: Text(
                          quote.symbol[0],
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
                      Text(
                        quote.symbol,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Stock.fromSymbol(quote.symbol)?.name ?? '',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${quote.ltp.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: changeColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${isPositive ? '+' : ''}${quote.change.toStringAsFixed(2)} (${isPositive ? '+' : ''}${quote.changePercent.toStringAsFixed(2)}%)',
                        style: TextStyle(
                          color: changeColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.onDelete != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: Colors.grey.shade400),
                    onPressed: widget.onDelete,
                    tooltip: 'Remove',
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
