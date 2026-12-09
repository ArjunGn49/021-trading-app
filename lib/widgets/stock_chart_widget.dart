import 'dart:async';
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/stock.dart';
import '../providers/market_provider.dart';

enum StockChartType { line, candlestick }

class _CandlePoint {
  final DateTime time;
  final double open;
  final double high;
  final double low;
  final double close;

  const _CandlePoint({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
  });

  CandlestickSpot toSpot(int index) => CandlestickSpot(
        x: index.toDouble(),
        open: open,
        high: high,
        low: low,
        close: close,
      );
}

class StockChartWidget extends ConsumerStatefulWidget {
  final String symbol;
  final double? height;
  final StockChartType? initialChartType;

  const StockChartWidget({
    super.key,
    required this.symbol,
    this.height,
    this.initialChartType,
  });

  @override
  ConsumerState<StockChartWidget> createState() => _StockChartWidgetState();
}

class _StockChartWidgetState extends ConsumerState<StockChartWidget> {
  static const Duration _intradayCandleDuration = Duration(minutes: 10);

  String _timeframe = '1D';
  late StockChartType _chartType;
  late List<_CandlePoint> _candles;
  Timer? _repaintTimer;
  DateTime _lastPaintTime = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _chartType = widget.initialChartType ?? ref.read(defaultChartTypeProvider);
    final initialQuote = ref.read(stockQuoteProvider(widget.symbol));
    _candles = _buildInitialCandles(
      initialQuote.ltp,
      _timeframe,
      initialQuote.lastUpdated,
    );
  }

  @override
  void dispose() {
    _repaintTimer?.cancel();
    super.dispose();
  }

  DateTime _bucketStart(DateTime dt, String timeframe) {
    switch (timeframe) {
      case '1D':
        return DateTime(
          dt.year,
          dt.month,
          dt.day,
          dt.hour,
          (dt.minute ~/ 10) * 10,
        );
      case '1W':
        return DateTime(dt.year, dt.month, dt.day, (dt.hour ~/ 8) * 8);
      case '1M':
        return DateTime(dt.year, dt.month, dt.day);
      case '1Y':
        return DateTime(dt.year, dt.month, 1);
      default:
        final quarterMonth = ((dt.month - 1) ~/ 3) * 3 + 1;
        return DateTime(dt.year, quarterMonth, 1);
    }
  }

  Duration _bucketStep(String timeframe) {
    switch (timeframe) {
      case '1D':
        return _intradayCandleDuration;
      case '1W':
        return const Duration(hours: 8);
      case '1M':
        return const Duration(days: 2);
      case '1Y':
        return const Duration(days: 30);
      default:
        return const Duration(days: 90);
    }
  }

  List<_CandlePoint> _buildInitialCandles(
    double currentLtp,
    String timeframe,
    DateTime referenceTime,
  ) {
    final seed = widget.symbol.hashCode ^ timeframe.hashCode;
    final seededRandom = Random(seed);
    const count = 20;
    final multiplier = switch (timeframe) {
      '1D' => 0.004,
      '1W' => 0.012,
      '1M' => 0.025,
      '1Y' => 0.06,
      _ => 0.1,
    };
    final volatility = max(1.0, currentLtp * multiplier);

    final closes = List<double>.filled(count, currentLtp);
    double cursor = currentLtp;
    for (int i = count - 2; i >= 0; i--) {
      cursor -= (seededRandom.nextDouble() - 0.48) * volatility;
      if (cursor < 10.0) cursor = 10.0;
      closes[i] = double.parse(cursor.toStringAsFixed(2));
    }

    final latestBucket = _bucketStart(referenceTime, timeframe);
    final step = _bucketStep(timeframe);

    final points = <_CandlePoint>[];
    for (int i = 0; i < count; i++) {
      final open = i == 0
          ? double.parse(
              max(10.0, closes[0] - (seededRandom.nextDouble() - 0.5) * volatility * 0.6)
                  .toStringAsFixed(2),
            )
          : closes[i - 1];
      final close = closes[i];
      final wickUp = seededRandom.nextDouble() * volatility * 0.45;
      final wickDown = seededRandom.nextDouble() * volatility * 0.45;
      final high = double.parse((max(open, close) + wickUp).toStringAsFixed(2));
      final low = double.parse(max(10.0, min(open, close) - wickDown).toStringAsFixed(2));
      final time = latestBucket.subtract(
        Duration(minutes: step.inMinutes * (count - 1 - i)),
      );

      points.add(
        _CandlePoint(
          time: time,
          open: open,
          high: high,
          low: low,
          close: close,
        ),
      );
    }
    return points;
  }

  void _applyLiveTick(StockQuote quote) {
    if (_candles.isEmpty) return;
    final newLtp = quote.ltp;
    final tickBucket = _bucketStart(quote.lastUpdated, _timeframe);
    final updated = List<_CandlePoint>.from(_candles);
    final last = updated.last;

    if (tickBucket.isAfter(last.time)) {
      // New 10-minute (or timeframe) candle starts
      if (updated.length >= 24) {
        updated.removeAt(0);
      }
      final open = last.close;
      updated.add(
        _CandlePoint(
          time: tickBucket,
          open: open,
          high: max(open, newLtp),
          low: min(open, newLtp),
          close: newLtp,
        ),
      );
    } else {
      // Update the current 10-minute candle in place as live ticks arrive
      updated[updated.length - 1] = _CandlePoint(
        time: last.time,
        open: last.open,
        high: max(last.high, newLtp),
        low: min(last.low, newLtp),
        close: newLtp,
      );
    }

    final tickRate = ref.read(tickRateProvider);
    if (tickRate <= 10) {
      setState(() {
        _candles = updated;
        _lastPaintTime = DateTime.now();
      });
      return;
    }

    _candles = updated;
    final now = DateTime.now();
    const minInterval = Duration(milliseconds: 100);
    final elapsed = now.difference(_lastPaintTime);
    if (elapsed >= minInterval) {
      _repaintTimer?.cancel();
      _lastPaintTime = now;
      setState(() {});
    } else if (!(_repaintTimer?.isActive ?? false)) {
      _repaintTimer = Timer(minInterval - elapsed, () {
        if (!mounted) return;
        _lastPaintTime = DateTime.now();
        setState(() {});
      });
    }
  }

  String _formatXAxisLabel(DateTime time) {
    switch (_timeframe) {
      case '1D':
        return DateFormat('HH:mm').format(time);
      case '1W':
        return DateFormat('EEE').format(time);
      case '1M':
        return DateFormat('dd MMM').format(time);
      case '1Y':
        return DateFormat('MMM').format(time);
      default:
        return DateFormat('MMM yy').format(time);
    }
  }

  String _formatYAxisLabel(double value, double range) {
    if (range < 10) {
      return '₹${value.toStringAsFixed(1)}';
    }
    return '₹${value.round()}';
  }

  FlTitlesData _buildTitlesData(
    BuildContext context, {
    required double minY,
    required double maxY,
  }) {
    final range = (maxY - minY).abs();
    final yInterval = range > 0 ? range / 3 : 1.0;
    final total = _candles.length;
    final xInterval = max(1, (total / 4).ceil()).toDouble();
    final textScaler = MediaQuery.textScalerOf(context);
    final leftReserved = textScaler.scale(54).clamp(54.0, 82.0);
    final bottomReserved = textScaler.scale(24).clamp(24.0, 38.0);

    return FlTitlesData(
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: leftReserved,
          interval: yInterval,
          getTitlesWidget: (value, meta) {
            if ((value - meta.min).abs() < yInterval * 0.15 && value != meta.min) {
              return const SizedBox.shrink();
            }
            return SideTitleWidget(
              meta: meta,
              space: 6,
              fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
              child: Text(
                _formatYAxisLabel(value, range),
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            );
          },
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: bottomReserved,
          interval: 1,
          getTitlesWidget: (value, meta) {
            if ((value - value.roundToDouble()).abs() > 0.05) {
              return const SizedBox.shrink();
            }
            final idx = value.round();
            if (idx < 0 || idx >= total) {
              return const SizedBox.shrink();
            }
            final step = xInterval.round();
            final isLast = idx == total - 1;
            final showTick = (idx % step == 0 && (total - 1 - idx) >= (step / 2).ceil()) || isLast;
            if (!showTick) {
              return const SizedBox.shrink();
            }
            return SideTitleWidget(
              meta: meta,
              space: 6,
              fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
              child: Text(
                _formatXAxisLabel(_candles[idx].time),
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quote = ref.watch(stockQuoteProvider(widget.symbol));

    ref.listen<StockQuote>(stockQuoteProvider(widget.symbol), (previous, next) {
      if (previous != null && previous.ltp != next.ltp) {
        _applyLiveTick(next);
      }
    });

    final isPositive = quote.change >= 0;
    final lineColor = isPositive ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    final candleSpots = List<CandlestickSpot>.generate(
      _candles.length,
      (i) => _candles[i].toSpot(i),
      growable: false,
    );
    final lineSpots = List<FlSpot>.generate(
      _candles.length,
      (i) => FlSpot(i.toDouble(), _candles[i].close),
      growable: false,
    );

    double minY = _candles.map((c) => c.low).reduce(min);
    double maxY = _candles.map((c) => c.high).reduce(max);
    final range = maxY - minY;
    final pad = range > 0 ? range * 0.12 : max(1.0, quote.ltp * 0.01);
    minY = max(0.0, minY - pad);
    maxY = maxY + pad;

    final yGridInterval = (maxY - minY) > 0 ? (maxY - minY) / 3 : 1.0;
    final titlesData = _buildTitlesData(context, minY: minY, maxY: maxY);

    final chartBody = RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 14, 14, 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFBFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFECEEF2)),
        ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final plotWidth = max(120.0, constraints.maxWidth - 60);
          final candleBodyWidth = (plotWidth / max(1, _candles.length) * 0.48).clamp(3.5, 11.0);

          return _chartType == StockChartType.line
              ? LineChart(
                  LineChartData(
                    minX: 0,
                    maxX: (_candles.length - 1).toDouble(),
                    minY: minY,
                    maxY: maxY,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: yGridInterval,
                      getDrawingHorizontalLine: (value) => const FlLine(
                        color: Color(0xFFF1F5F9),
                        strokeWidth: 1,
                      ),
                    ),
                    titlesData: titlesData,
                    borderData: FlBorderData(show: false),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) => const Color(0xFF0F172A),
                        getTooltipItems: (spots) => spots.map((s) {
                          final idx = s.x.round().clamp(0, _candles.length - 1);
                          final timeStr = _formatXAxisLabel(_candles[idx].time);
                          return LineTooltipItem(
                            '$timeStr · ₹${s.y.toStringAsFixed(2)}',
                            GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: lineSpots,
                        isCurved: true,
                        color: lineColor,
                        barWidth: 2,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              lineColor.withValues(alpha: 0.14),
                              lineColor.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : CandlestickChart(
                  CandlestickChartData(
                    candlestickSpots: candleSpots,
                    minX: -0.5,
                    maxX: _candles.length - 0.5,
                    minY: minY,
                    maxY: maxY,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: yGridInterval,
                      getDrawingHorizontalLine: (value) => const FlLine(
                        color: Color(0xFFF1F5F9),
                        strokeWidth: 1,
                      ),
                    ),
                    titlesData: titlesData,
                    borderData: FlBorderData(show: false),
                    candlestickPainter: DefaultCandlestickPainter(
                      candlestickStyleProvider: (spot, _) {
                        final bullish = spot.close >= spot.open;
                        final color = bullish ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
                        return CandlestickStyle(
                          lineColor: color,
                          lineWidth: 1.4,
                          bodyStrokeColor: color,
                          bodyStrokeWidth: 0,
                          bodyFillColor: color,
                          bodyWidth: candleBodyWidth,
                          bodyRadius: 1.5,
                        );
                      },
                    ),
                candlestickTouchData: CandlestickTouchData(
                  enabled: true,
                  touchSpotThreshold: 8,
                  touchTooltipData: CandlestickTouchTooltipData(
                    getTooltipColor: (_) => const Color(0xFF0F172A),
                    getTooltipItems: (painter, spot, index) {
                      final timeStr = _formatXAxisLabel(
                        _candles[index.clamp(0, _candles.length - 1)].time,
                      );
                      return CandlestickTooltipItem(
                        '$timeStr\n'
                        'O ₹${spot.open.toStringAsFixed(2)}\n'
                        'H ₹${spot.high.toStringAsFixed(2)}\n'
                        'L ₹${spot.low.toStringAsFixed(2)}\n'
                        'C ₹${spot.close.toStringAsFixed(2)}',
                        textStyle: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      );
                    },
                  ),
                ),
              ),
          );
        },
      ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Minimal Timeframe Pills + 10m Interval Badge + Line/Candlestick Icon Toggle
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['1D', '1W', '1M', '1Y', 'ALL'].map((tf) {
                    final isSelected = _timeframe == tf;
                    return Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _timeframe = tf;
                            _candles = _buildInitialCandles(
                              quote.ltp,
                              tf,
                              quote.lastUpdated,
                            );
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF0F172A) : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            tf,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            if (_timeframe == '1D') ...[
              Text(
                '10m',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ChartTypeIconButton(
                    icon: Icons.show_chart_rounded,
                    tooltip: 'Line Graph',
                    isSelected: _chartType == StockChartType.line,
                    onTap: () => setState(() => _chartType = StockChartType.line),
                  ),
                  _ChartTypeIconButton(
                    icon: Icons.candlestick_chart_rounded,
                    tooltip: 'Candlestick Chart',
                    isSelected: _chartType == StockChartType.candlestick,
                    onTap: () => setState(() => _chartType = StockChartType.candlestick),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.height != null)
          SizedBox(height: widget.height, child: chartBody)
        else
          Expanded(child: chartBody),
      ],
    );
  }
}

class _ChartTypeIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool isSelected;
  final VoidCallback onTap;

  const _ChartTypeIconButton({
    required this.icon,
    required this.tooltip,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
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
          child: Icon(
            icon,
            size: 17,
            color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}
