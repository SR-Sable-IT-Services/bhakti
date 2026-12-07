import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A simple five-petal lotus, drawn in code (no image asset), used as a quiet
/// decoration. Always wrap it in ExcludeSemantics.
class LotusMotif extends StatelessWidget {
  const LotusMotif({required this.color, this.size = 96, super.key});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 0.62), painter: _LotusPainter(color));
}

class _LotusPainter extends CustomPainter {
  const _LotusPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final base = Offset(size.width / 2, size.height);
    final len = size.height * 0.98;
    // Outer petals first, centre petal last and slightly longer.
    for (final (deg, scale) in [
      (-62.0, 0.78),
      (62.0, 0.78),
      (-31.0, 0.92),
      (31.0, 0.92),
      (0.0, 1.0),
    ]) {
      canvas
        ..save()
        ..translate(base.dx, base.dy)
        ..rotate(deg * math.pi / 180);
      final l = len * scale;
      final w = size.width * 0.17;
      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-w, -l * 0.45, 0, -l)
        ..quadraticBezierTo(w, -l * 0.45, 0, 0)
        ..close();
      canvas
        ..drawPath(petal, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_LotusPainter old) => old.color != color;
}
