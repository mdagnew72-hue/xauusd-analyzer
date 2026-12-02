import 'dart:math';
import 'package:flutter/material.dart';
import '../models/candle.dart';
import '../models/signal.dart';

class CandleChart extends StatefulWidget {
  final List<Candle> candles;
  final List<double?> fastEma;
  final List<double?> slowEma;
  final List<Signal> signals;

  const CandleChart({
    super.key,
    required this.candles,
    required this.fastEma,
    required this.slowEma,
    required this.signals,
  });

  @override
  State<CandleChart> createState() => _CandleChartState();
}

class _CandleChartState extends State<CandleChart> {
  double _scaleX = 1.0;
  double _offsetX = 0.0;
  double _baseScaleX = 1.0;

  @override
  Widget build(BuildContext context) {
    if (widget.candles.isEmpty) {
      return const Center(child: Text('No chart data available.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onScaleStart: (details) => _baseScaleX = _scaleX,
          onScaleUpdate: (details) {
            setState(() {
              _scaleX = (_baseScaleX * details.scale).clamp(0.5, 10.0);
            });
          },
          onHorizontalDragUpdate: (details) {
            setState(() {
              _offsetX = (_offsetX - details.delta.dx).clamp(0.0, max(0.0, (widget.candles.length * 12.0 * _scaleX) - constraints.maxWidth));
            });
          },
          child: CustomPaint(
class ChartPainter extends CustomPainter {
  final List<Candle> candles;
  final List<double?> fastEma;
  final List<double?> slowEma;
  final List<Signal> signals;
  final double scaleX;
  final double offsetX;

  ChartPainter({
    required this.candles,
    required this.fastEma,
    required this.slowEma,
    required this.signals,
    required this.scaleX,
    required this.offsetX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double candleWidth = 10.0 * scaleX;
    final double spacing = 2.0 * scaleX;

    double minPrice = double.infinity;
    double maxPrice = double.negativeInfinity;

    for (var c in candles) {
      if (c.low < minPrice) minPrice = c.low;
      if (c.high > maxPrice) maxPrice = c.high;
    }

    if (minPrice == maxPrice) {
      minPrice -= 1;
      maxPrice += 1;
    }

    double priceRange = maxPrice - minPrice;
    double chartHeight = size.height - 40;

    double priceToY(double price) {
      return chartHeight - ((price - minPrice) / priceRange) * chartHeight + 20;
    }

    final paintGrid = Paint()..color = Colors.grey.withOpacity(0.2)..strokeWidth = 1.0;
    for (int i = 0; i <= 5; i++) {
      double y = 20 + (chartHeight / 5) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paintGrid);
      double priceVal = maxPrice - (priceRange / 5) * i;
      TextPainter(
        text: TextSpan(text: priceVal.toStringAsFixed(1), style: const TextStyle(color: Colors.grey, fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(size.width - 50, y - 6));
    }

    canvas.save();
    canvas.translate(-offsetX, 0);

    final paintGreen = Paint()..color = Colors.green;
    final paintRed = Paint()..color = Colors.red;
    final paintWick = Paint()..strokeWidth = 1.5;

    final paintFastEma = Paint()..color = Colors.blue..strokeWidth = 1.5..style = PaintingStyle.stroke;
    final paintSlowEma = Paint()..color = Colors.amber..strokeWidth = 1.5..style = PaintingStyle.stroke;

    Path fastEmaPath = Path();
    Path slowEmaPath = Path();
    bool fastStarted = false;
    bool slowStarted = false;

    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      double x = i * (candleWidth + spacing) + candleWidth / 2;

      if (x + candleWidth < offsetX || x - candleWidth > offsetX + size.width) continue;

      double openY = priceToY(c.open);
      double closeY = priceToY(c.close);
      double highY = priceToY(c.high);
      double lowY = priceToY(c.low);

      bool isGreen = c.close >= c.open;
      paintWick.color = isGreen ? Colors.green : Colors.red;
      canvas.drawLine(Offset(x, highY), Offset(x, lowY), paintWick);

      double top = min(openY, closeY);
      double bottom = max(openY, closeY);
      double bodyHeight = max(1.0, bottom - top);
      canvas.drawRect(Rect.fromLTWH(x - candleWidth / 2, top, candleWidth, bodyHeight), isGreen ? paintGreen : paintRed);

      if (i < fastEma.length && fastEma[i] != null) {
        double ey = priceToY(fastEma[i]!);
        if (!fastStarted) {
          fastEmaPath.moveTo(x, ey);
          fastStarted = true;
        } else {
          fastEmaPath.lineTo(x, ey);
        }
      }

      if (i < slowEma.length && slowEma[i] != null) {
        double ey = priceToY(slowEma[i]!);
        if (!slowStarted) {
          slowEmaPath.moveTo(x, ey);
          slowStarted = true;
        } else {
          slowEmaPath.lineTo(x, ey);
        }
      }
    }

    if (fastStarted) canvas.drawPath(fastEmaPath, paintFastEma);
    if (slowStarted) canvas.drawPath(slowEmaPath, paintSlowEma);

    for (var sig in signals) {
      int idx = candles.indexWhere((c) => c.time.isAtSameMomentAs(sig.time) || c.time.difference(sig.time).inMinutes.abs() < 5);
      if (idx != -1) {
        double x = idx * (candleWidth + spacing) + candleWidth / 2;
        if (sig.type == SignalType.buy) {
          _drawArrow(canvas, x, priceToY(candles[idx].low) + 15, true);
        } else if (sig.type == SignalType.sell) {
          _drawArrow(canvas, x, priceToY(candles[idx].high) - 15, false);
        }
      }
    }

    canvas.restore();
  }

  void _drawArrow(Canvas canvas, double x, double y, bool isUp) {
    final paint = Paint()..color = isUp ? Colors.green : Colors.red..style = PaintingStyle.fill;
    final path = Path();
    if (isUp) {
      path.moveTo(x, y - 10);
      path.lineTo(x - 6, y);
      path.lineTo(x + 6, y);
    } else {
      path.moveTo(x, y + 10);
      path.lineTo(x - 6, y);
      path.lineTo(x + 6, y);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant ChartPainter oldDelegate) {
    return oldDelegate.scaleX != scaleX || oldDelegate.offsetX != offsetX || oldDelegate.candles.length != candles.length;
  }
}

            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: ChartPainter(
              candles: widget.candles,
              fastEma: widget.fastEma,
              slowEma: widget.slowEma,
              signals: widget.signals,
              scaleX: _scaleX,
              offsetX: _offsetX,
            ),
          ),
        );
      },
    );
  }
}
