import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';
import 'responsive.dart';

/// Borde de papel rasgado que separa secciones, como en la referencia.
class TornDivider extends StatelessWidget {
  const TornDivider({
    super.key,
    required this.color,
    this.height = 26,
    this.teeth = 34,
  });

  final Color color;
  final double height;
  final int teeth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _TornPainter(color: color, teeth: teeth),
      ),
    );
  }
}

class _TornPainter extends CustomPainter {
  const _TornPainter({required this.color, required this.teeth});

  final Color color;
  final int teeth;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, 0);
    path.lineTo(size.width, 0);
    final step = size.width / teeth;
    final base = size.height * 0.5;
    final amplitude = size.height * 0.5;

    var currentX = size.width;
    var index = 0;
    while (currentX > 0) {
      final nextX = math.max(0.0, currentX - step);
      final peak = index.isEven ? base - amplitude : base + amplitude;
      path.lineTo(nextX + step * 0.45, peak);
      path.lineTo(nextX, base);
      currentX = nextX;
      index++;
    }

    path
      ..lineTo(0, 0)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TornPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.teeth != teeth;
}

/// Trayectoria de reparto trazada a partir de la posición de las tarjetas.
class RouteMap extends StatelessWidget {
  const RouteMap({
    super.key,
    required this.progress,
    required this.path,
    required this.scale,
  });

  final ValueListenable<double> progress;
  final Path path;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _RoutePainter(
        path: path,
        progress: progress,
        reduceMotion: context.reduceMotion,
        scale: scale,
      ),
    );
  }
}

class _RoutePainter extends CustomPainter {
  _RoutePainter({
    required this.path,
    required this.progress,
    required this.reduceMotion,
    required this.scale,
  }) : super(repaint: reduceMotion ? null : progress);

  final Path path;
  final ValueListenable<double> progress;
  final bool reduceMotion;
  final double scale;

  late final _metric = path.computeMetrics().first;
  late final _dashes = _makeDashes();

  Path _makeDashes() {
    final dashes = Path();
    final dashLength = 17 * scale;
    final gapLength = 13 * scale;
    for (
      var distance = 0.0;
      distance < _metric.length;
      distance += dashLength + gapLength
    ) {
      final end = math.min(distance + dashLength, _metric.length);
      dashes.addPath(_metric.extractPath(distance, end), Offset.zero);
    }
    return dashes;
  }

  static final _plane = Path()
    ..moveTo(25, 0)
    ..quadraticBezierTo(21, -3.7, 13, -3.7)
    ..lineTo(4, -3.7)
    ..lineTo(-6, -17)
    ..quadraticBezierTo(-8, -19, -12, -18)
    ..lineTo(-7, -3.7)
    ..lineTo(-15, -3.7)
    ..lineTo(-20, -9)
    ..lineTo(-23, -9)
    ..lineTo(-20, 0)
    ..lineTo(-23, 9)
    ..lineTo(-20, 9)
    ..lineTo(-15, 3.7)
    ..lineTo(-7, 3.7)
    ..lineTo(-12, 18)
    ..quadraticBezierTo(-8, 19, -6, 17)
    ..lineTo(4, 3.7)
    ..lineTo(13, 3.7)
    ..quadraticBezierTo(21, 3.7, 25, 0)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _dashes,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2 * scale
        ..strokeCap = StrokeCap.round
        ..color = CravColors.mustardDark.withValues(alpha: 0.62),
    );

    final fraction = reduceMotion ? 0.5 : progress.value.clamp(0.0, 1.0);
    final tangent = _metric.getTangentForOffset(_metric.length * fraction);
    if (tangent == null) return;

    canvas.save();
    canvas.translate(tangent.position.dx, tangent.position.dy);
    canvas.rotate(math.atan2(tangent.vector.dy, tangent.vector.dx));
    canvas.scale(scale);

    canvas.drawPath(
      _plane.shift(const Offset(0, 3)),
      Paint()..color = CravColors.crav.withValues(alpha: 0.23),
    );
    canvas.drawPath(_plane, Paint()..color = CravColors.cream);
    canvas.drawPath(
      _plane,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = CravColors.crav,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(9, -1.25, 9, 2.5),
        const Radius.circular(1.25),
      ),
      Paint()..color = CravColors.red,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) =>
      oldDelegate.path != path ||
      oldDelegate.progress != progress ||
      oldDelegate.reduceMotion != reduceMotion ||
      oldDelegate.scale != scale;
}

/// Rayos y anillo punteado detrás del sticker del pollo en el CTA.
class BurstPainter extends StatelessWidget {
  const BurstPainter({super.key, this.color = CravColors.red});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BurstPainter(color: color),
      size: Size.infinite,
    );
  }
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2;
    final rayPaint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final inner =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius * 0.72);
      final outer =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius * 0.92);
      canvas.drawLine(inner, outer, rayPaint);
    }

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = CravColors.crav.withValues(alpha: 0.45);
    final path = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius * 0.66));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + 5, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), ring);
        distance = next + 9;
      }
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) => oldDelegate.color != color;
}

/// Círculo discontinuo del "plato" del sándwich.
class DashedPlatePainter extends CustomPainter {
  const DashedPlatePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final color = CravColors.beige.withValues(alpha: 0.22);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = color;
    final path = Path()
      ..addOval(Rect.fromCircle(center: center, radius: size.width / 2 - 3));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + 12, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + 10;
      }
    }

    canvas.drawCircle(
      center,
      size.width / 2 - 3,
      Paint()
        ..shader = RadialGradient(
          colors: [
            CravColors.mustard.withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: size.width / 2)),
    );
  }

  @override
  bool shouldRepaint(DashedPlatePainter oldDelegate) => false;
}
