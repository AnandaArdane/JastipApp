import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

/// Kotak dengan garis putus-putus (border: 1.5px dashed di papan opsi A).
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    super.key,
    required this.child,
    this.radius = AppRadius.input,
    this.color = AppColors.ink,
    this.width = AppSize.line,
  });

  final Widget child;
  final double radius;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _DashedPainter(radius, color, width), child: child);
}

class _DashedPainter extends CustomPainter {
  _DashedPainter(this.radius, this.color, this.width);

  final double radius;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final r = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(width / 2),
      Radius.circular(radius),
    );
    final dash = width * 3, gap = width * 2;
    for (final m in (Path()..addRRect(r)).computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, (d + dash).clamp(0, m.length)), p);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) =>
      old.radius != radius || old.color != color || old.width != width;
}
