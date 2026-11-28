import 'dart:math' as math;

import 'package:flutter/material.dart';

class WeightChartPoint {
  const WeightChartPoint(this.date, this.weight);

  final DateTime date;
  final double weight;
}

class ClientDetailsWeightChart extends StatefulWidget {
  const ClientDetailsWeightChart({super.key, required this.points});

  final List<WeightChartPoint> points;

  @override
  State<ClientDetailsWeightChart> createState() =>
      _ClientDetailsWeightChartState();
}

class _ClientDetailsWeightChartState extends State<ClientDetailsWeightChart> {
  int? _selectedIndex;

  void _selectPoint(Offset position, Size size) {
    final index = _WeightChartPainter(
      points: widget.points,
    ).findPoint(position, size);

    if (index != _selectedIndex) {
      setState(() => _selectedIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 210,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 16, 16, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7F2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);

          return MouseRegion(
            onHover: (event) {
              _selectPoint(event.localPosition, size);
            },
            onExit: (_) {
              setState(() => _selectedIndex = null);
            },
            child: GestureDetector(
              onTapUp: (details) {
                _selectPoint(details.localPosition, size);
              },
              child: CustomPaint(
                painter: _WeightChartPainter(
                  points: widget.points,
                  selectedIndex: _selectedIndex,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  const _WeightChartPainter({required this.points, this.selectedIndex});

  final List<WeightChartPoint> points;
  final int? selectedIndex;

  List<Offset> _pointOffsets(Size size) {
    final chartRect = Rect.fromLTWH(28, 10, size.width - 38, size.height - 32);
    final weights = points.map((point) => point.weight).toList();
    final minimum = math.max(0.0, weights.reduce(math.min) - 5);
    final maximum = weights.reduce(math.max) + 5;

    return [
      for (var index = 0; index < weights.length; index++)
        Offset(
          chartRect.left +
              chartRect.width * index / math.max(1, weights.length - 1),
          chartRect.bottom -
              ((weights[index] - minimum) / (maximum - minimum)) *
                  chartRect.height,
        ),
    ];
  }

  int? findPoint(Offset position, Size size) {
    if (points.isEmpty) return null;
    final offsets = _pointOffsets(size);
    for (var index = 0; index < offsets.length; index++) {
      if ((offsets[index] - position).distance <= 16) return index;
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final chartRect = Rect.fromLTWH(28, 10, size.width - 38, size.height - 32);
    final gridPaint = Paint()
      ..color = const Color(0xFF9EB998).withValues(alpha: 0.3)
      ..strokeWidth = 1;
    final linePaint = Paint()
      ..color = const Color(0xFF055F67)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final pointPaint = Paint()
      ..color = const Color(0xFF67917D)
      ..style = PaintingStyle.fill;
    final weights = points.map((point) => point.weight).toList();
    final minimum = math.max(0.0, weights.reduce(math.min) - 5);
    final maximum = weights.reduce(math.max) + 5;

    for (var index = 0; index < 4; index++) {
      final y = chartRect.top + chartRect.height * index / 3;
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );
      final value = maximum - (maximum - minimum) * index / 3;
      final label = TextPainter(
        text: TextSpan(
          text: value.toStringAsFixed(0),
          style: const TextStyle(color: Color(0xFF67917D), fontSize: 9),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        Offset(chartRect.left - label.width - 6, y - label.height / 2),
      );
    }

    final offsets = _pointOffsets(size);
    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (final point in offsets.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, linePaint);

    for (final point in offsets) {
      canvas.drawCircle(point, 5, pointPaint);
      canvas.drawCircle(point, 2, Paint()..color = const Color(0xFFFCFCF9));
    }

    if (selectedIndex != null && selectedIndex! < points.length) {
      final point = offsets[selectedIndex!];
      final textPainter = TextPainter(
        text: TextSpan(
          text: '${points[selectedIndex!].weight.toStringAsFixed(1)} kg',
          style: const TextStyle(
            color: Color(0xFF055F67),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final bubble = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(point.dx, point.dy - 18),
          width: textPainter.width + 12,
          height: textPainter.height + 8,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(bubble, Paint()..color = const Color(0xFFC4F1DD));
      textPainter.paint(canvas, Offset(bubble.left + 6, bubble.top + 4));
    }

    for (var index = 0; index < points.length; index++) {
      final x =
          chartRect.left +
          chartRect.width * index / math.max(1, points.length - 1);
      final date = points[index].date;
      final label = '${date.day}/${date.month}';
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(color: Color(0xFF67917D), fontSize: 9),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, chartRect.bottom + 9),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
