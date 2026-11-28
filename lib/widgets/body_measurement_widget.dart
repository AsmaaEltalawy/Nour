import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:muscle_map/muscle_map.dart';
import 'package:nour/viewmodels/body_measurement_view_model.dart';

class BodyMeasurementWidget extends StatelessWidget {
  const BodyMeasurementWidget({super.key, required this.viewModel});

  final BodyMeasurementViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxWidth.isFinite
            ? math.min(1.0, constraints.maxWidth / 360)
            : 1.0;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Body',
              style: TextStyle(
                color: Color(0xFF055F67),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 360 * scale,
              height: 511 * scale,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 360,
                  height: 511,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Center(
                        child: Transform.scale(
                          scale: 1.5,
                          child: SizedBox(
                            width: 400,
                            height: 520,
                            child: MusclePickerMap(
                              map: viewModel.bodyMap,
                              width: 400,
                              height: 520,
                              actAsToggle: false,
                              isEditing: false,
                              strokeColor: const Color(0xFF67917D),
                              strokeWidth: 0.8,
                              selectedColor: const Color(0xFF9EB998),
                              onChanged: (_) {},
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _BodyMeasurementArrowsPainter(),
                          ),
                        ),
                      ),
                      _MeasurementCallout(
                        label: 'Chest',
                        value: viewModel.chestLabel,
                        left: 274,
                        top: 126,
                      ),
                      _MeasurementCallout(
                        label: 'Waist',
                        value: viewModel.waistLabel,
                        left: 274,
                        top: 202,
                      ),
                      _MeasurementCallout(
                        label: 'Hip',
                        value: viewModel.hipLabel,
                        left: 274,
                        top: 278,
                      ),
                      _MeasurementCallout(
                        label: 'Height',
                        value: viewModel.heightLabel,
                        left: -12,
                        top: 226,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MeasurementCallout extends StatelessWidget {
  const _MeasurementCallout({
    required this.label,
    required this.value,
    required this.left,
    required this.top,
  });

  final String label;
  final String value;
  final double left;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFF9EB998)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x18055F67),
              blurRadius: 5,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          '$label: $value',
          style: const TextStyle(
            color: Color(0xFF055F67),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _BodyMeasurementArrowsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF67917D)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    final arrowPaint = Paint()
      ..color = const Color(0xFF67917D)
      ..style = PaintingStyle.fill;

    void drawArrow(Offset start, Offset end) {
      canvas.drawLine(start, end, linePaint);

      final direction = end - start;
      final length = direction.distance;
      if (length == 0) return;

      final unit = direction / length;
      final perpendicular = Offset(-unit.dy, unit.dx);
      final base = end - unit * 7;
      final path = Path()
        ..moveTo(end.dx, end.dy)
        ..lineTo(base.dx + perpendicular.dx * 4, base.dy + perpendicular.dy * 4)
        ..lineTo(base.dx - perpendicular.dx * 4, base.dy - perpendicular.dy * 4)
        ..close();
      canvas.drawPath(path, arrowPaint);
    }

    drawArrow(const Offset(244, 151), const Offset(274, 151));
    drawArrow(const Offset(244, 227), const Offset(274, 227));
    drawArrow(const Offset(244, 303), const Offset(274, 303));
    drawArrow(const Offset(105, 481), const Offset(105, 30));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
