import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/stock.dart';
import '../providers/market_provider.dart';

class StockRowWidget extends ConsumerStatefulWidget {
  final String symbol;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final bool showDragHandle;
  final int? dragIndex;

  const StockRowWidget({
    super.key,
    required this.symbol,
    required this.onTap,
    this.onDelete,
    this.showDragHandle = false,
    this.dragIndex,
  });

  @override
  ConsumerState<StockRowWidget> createState() => _StockRowWidgetState();
}

class _StockRowWidgetState extends ConsumerState<StockRowWidget> {
  Color? _flashColor;
  Timer? _flashTimer;

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  void _triggerFlash(PriceDirection direction) {
    if (direction == PriceDirection.same) return;
    final color = direction == PriceDirection.up
        ? const Color(0xFF16A34A).withValues(alpha: 0.08)
        : const Color(0xFFDC2626).withValues(alpha: 0.08);

    _flashTimer?.cancel();
    setState(() {
      _flashColor = color;
    });

    _flashTimer = Timer(const Duration(milliseconds: 350), () {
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

    ref.listen<StockQuote>(stockQuoteProvider(widget.symbol), (previous, next) {
      if (previous != null && previous.ltp != next.ltp) {
        _triggerFlash(next.direction);
      }
    });

    final isPositive = quote.change >= 0;
    final changeColor = isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    Widget? dragHandle;
    if (widget.showDragHandle) {
      const icon = Padding(
        padding: EdgeInsets.only(right: 10),
        child: Icon(Icons.drag_indicator_rounded, color: Color(0xFFCBD5E1), size: 18),
      );
      dragHandle = widget.dragIndex != null
          ? ReorderableDragStartListener(index: widget.dragIndex!, child: icon)
          : icon;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      color: _flashColor ?? Colors.white,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFF1F5F9), width: 1),
              ),
            ),
            child: Row(
              children: [
                ?dragHandle,
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFECEEF2)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.network(
                      'https://logo.clearbit.com/${Stock.fromSymbol(quote.symbol)?.domain ?? ''}',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Text(
                          quote.symbol[0],
                          style: const TextStyle(
                            color: Color(0xFF334155),
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        quote.symbol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Stock.fromSymbol(quote.symbol)?.name ?? '',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 5,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '₹${quote.ltp.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: Color(0xFF0F172A),
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${isPositive ? '+' : ''}${quote.change.toStringAsFixed(2)} (${isPositive ? '+' : ''}${quote.changePercent.toStringAsFixed(2)}%)',
                          style: TextStyle(
                            color: changeColor,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.onDelete != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 17, color: Color(0xFF94A3B8)),
                    onPressed: widget.onDelete,
                    tooltip: 'Remove',
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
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
