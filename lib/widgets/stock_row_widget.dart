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
        ? Colors.green.withValues(alpha: 0.25)
        : Colors.red.withValues(alpha: 0.25);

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
        ? Colors.green.shade700
        : Colors.red.shade700;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      color: _flashColor ?? Colors.transparent,
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: widget.onTap,
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.showDragHandle)
                const Padding(
                  padding: EdgeInsets.only(right: 8.0),
                  child: Icon(Icons.drag_handle, color: Colors.grey),
                ),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: CachedNetworkImage(
                  imageUrl: 'https://logo.clearbit.com/${Stock.fromSymbol(quote.symbol)?.domain ?? ''}',
                  width: 40,
                  height: 40,
                  fit: BoxFit.contain,
                  placeholder: (context, url) => Container(
                    width: 40,
                    height: 40,
                    color: Colors.grey.shade800,
                    child: Center(
                      child: Text(
                        quote.symbol[0],
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    width: 40,
                    height: 40,
                    color: Colors.grey.shade800,
                    child: Center(
                      child: Text(
                        quote.symbol[0],
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          title: Text(
            quote.symbol,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          subtitle: Text(
            Stock.fromSymbol(quote.symbol)?.name ?? '',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${quote.ltp.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive
                            ? Icons.arrow_drop_up
                            : Icons.arrow_drop_down,
                        color: changeColor,
                        size: 20,
                      ),
                      Text(
                        '${isPositive ? '+' : ''}${quote.change.toStringAsFixed(2)} (${isPositive ? '+' : ''}${quote.changePercent.toStringAsFixed(2)}%)',
                        style: TextStyle(
                          color: changeColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (widget.onDelete != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                  onPressed: widget.onDelete,
                  tooltip: 'Remove from watchlist',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
