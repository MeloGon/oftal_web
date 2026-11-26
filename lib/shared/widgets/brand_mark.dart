import 'package:flutter/material.dart';
import 'package:oftal_web/core/theme/theme.dart';

/// Marca de Optinova: cuadro punteado con el "lente" (mismo dibujo que Angular).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40, this.background});

  final double size;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      painter: _DashedBorderPainter(color: c.borderStrong),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, borderRadius: AppRadius.md),
        alignment: Alignment.center,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: c.primary, width: 2),
            boxShadow: [BoxShadow(color: c.primarySubtle, spreadRadius: 3)],
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      );
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 6) {
        canvas.drawPath(metric.extractPath(d, d + 3), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}
