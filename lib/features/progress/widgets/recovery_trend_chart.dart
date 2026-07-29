import 'package:flutter/material.dart';

import '../../../core/theme/theme_extensions.dart';

/// Custom-painted line chart showing the recovery-time trend across recent
/// sessions (lower is better).
class RecoveryTrendChart extends StatelessWidget {
  const RecoveryTrendChart({super.key, required this.values});

  /// Recovery times in seconds, oldest first.
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      height: 120,
      width: double.infinity,
      child: CustomPaint(
        painter: _TrendPainter(values: values, colors: colors),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({required this.values, required this.colors});

  final List<double> values;
  final dynamic colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final range = (maxValue - minValue).abs() < 0.01 ? 1 : maxValue - minValue;

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? 0.0
          : (i / (values.length - 1)) * size.width;
      final normalized = (values[i] - minValue) / range;
      final y =
          size.height - (normalized * size.height * 0.8) - size.height * 0.1;
      points.add(Offset(x, y));
    }

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..shader = (colors.primaryGradient as LinearGradient).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = colors.secondaryAccent as Color;
    for (final p in points) {
      canvas.drawCircle(p, 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.values != values;
}
