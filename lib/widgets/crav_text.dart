import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';
import 'responsive.dart';

/// Texto con contorno dibujado detrás del relleno, equivalente al
/// `-webkit-text-stroke` + `paint-order: stroke fill` de la web.
class StrokedText extends StatelessWidget {
  const StrokedText(
    this.text, {
    super.key,
    required this.style,
    required this.strokeColor,
    this.strokeWidth = 4,
    this.fillColor,
    this.textAlign = TextAlign.center,
    this.maxLines = 1,
    this.softWrap = false,
  });

  final String text;
  final TextStyle style;
  final Color strokeColor;
  final double strokeWidth;
  final Color? fillColor;
  final TextAlign textAlign;
  final int? maxLines;
  final bool softWrap;

  @override
  Widget build(BuildContext context) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = strokeColor;

    final strokeStyle = _styleWithForeground(style, paint);
    final fillStyle = style.copyWith(
      color: fillColor ?? style.color ?? CravColors.ink,
      foreground: null,
    );

    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              text,
              style: strokeStyle,
              textAlign: textAlign,
              maxLines: maxLines,
              softWrap: softWrap,
              overflow: TextOverflow.visible,
            ),
            Text(
              text,
              style: fillStyle,
              textAlign: textAlign,
              maxLines: maxLines,
              softWrap: softWrap,
              overflow: TextOverflow.visible,
            ),
          ],
        ),
      ),
    );
  }
}

/// Igual que [StrokedText] pero con una copia sólida desplazada detrás,
/// como la sombra dura roja de "Capa por capa".
class LayeredStrokedText extends StatelessWidget {
  const LayeredStrokedText(
    this.text, {
    super.key,
    required this.style,
    required this.strokeColor,
    this.strokeWidth = 4,
    this.fillColor,
    this.shadowColor,
    this.shadowOffset = const Offset(6, 6),
    this.textAlign = TextAlign.center,
  });

  final String text;
  final TextStyle style;
  final Color strokeColor;
  final double strokeWidth;
  final Color? fillColor;
  final Color? shadowColor;
  final Offset shadowOffset;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final fill = fillColor ?? style.color ?? CravColors.ink;
    final shadow = shadowColor;

    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (shadow != null)
              Transform.translate(
                offset: shadowOffset,
                child: Text(
                  text,
                  style: style.copyWith(color: shadow),
                  textAlign: textAlign,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            StrokedText(
              text,
              style: style,
              strokeColor: strokeColor,
              strokeWidth: strokeWidth,
              fillColor: fill,
              textAlign: textAlign,
            ),
          ],
        ),
      ),
    );
  }
}

/// Etiqueta girada tipo pegatina ("Top Crunch", "Crispy Fresh"...).
class StickerText extends StatelessWidget {
  const StickerText(
    this.text, {
    super.key,
    this.fillColor = CravColors.mustardDark,
    this.strokeColor = CravColors.beige,
    this.fontSize = 34,
    this.rotation = -0.1,
    this.strokeWidth = 5,
    this.textAlign = TextAlign.center,
  });

  final String text;
  final Color fillColor;
  final Color strokeColor;
  final double fontSize;
  final double rotation;
  final double strokeWidth;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: rotation,
      child: StrokedText(
        text,
        style: CravTextStyles.chunky.copyWith(
          fontSize: fontSize,
          color: fillColor,
        ),
        strokeColor: strokeColor,
        strokeWidth: strokeWidth,
        fillColor: fillColor,
        textAlign: textAlign,
        maxLines: 2,
        softWrap: true,
      ),
    );
  }
}

/// Línea de titular que siempre cabe: se escala con el ancho disponible.
class DisplayLine extends StatelessWidget {
  const DisplayLine(
    this.text, {
    super.key,
    this.color = CravColors.red,
    this.strokeColor = CravColors.beige,
    this.strokeWidth = 7,
    this.fontSize = 150,
    this.shadowColor,
    this.shadowOffset = const Offset(7, 7),
    this.height = 0.82,
  });

  final String text;
  final Color color;
  final Color strokeColor;
  final double strokeWidth;
  final double fontSize;
  final Color? shadowColor;
  final Offset shadowOffset;
  final double height;

  @override
  Widget build(BuildContext context) {
    final style = CravTextStyles.display.copyWith(
      fontSize: fontSize,
      height: height,
      color: color,
    );

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: shadowColor == null
          ? StrokedText(
              text,
              style: style,
              strokeColor: strokeColor,
              strokeWidth: strokeWidth,
              fillColor: color,
            )
          : LayeredStrokedText(
              text,
              style: style,
              strokeColor: strokeColor,
              strokeWidth: strokeWidth,
              fillColor: color,
              shadowColor: shadowColor,
              shadowOffset: shadowOffset,
            ),
    );
  }
}

/// `TextStyle` nuevo con `foreground`: no se puede combinar con `color`.
TextStyle _styleWithForeground(TextStyle base, Paint foreground) {
  return TextStyle(
    inherit: base.inherit,
    fontFamily: base.fontFamily,
    fontFamilyFallback: base.fontFamilyFallback,
    fontSize: base.fontSize,
    fontWeight: base.fontWeight,
    fontStyle: base.fontStyle,
    letterSpacing: base.letterSpacing,
    wordSpacing: base.wordSpacing,
    height: base.height,
    foreground: foreground,
  );
}

/// Sombra dura reutilizable para tarjetas y botones.
List<BoxShadow> hardShadow({
  Color color = CravColors.crav,
  double dx = 6,
  double dy = 6,
}) {
  return [
    BoxShadow(
      color: color,
      offset: Offset(dx, dy),
      blurRadius: 0,
      spreadRadius: 0,
    ),
  ];
}

/// Animación de elevación al pasar el dedo/ratón. En móvil no hace nada,
/// pero el contenido sigue visible y accesible.
class HoverLift extends StatefulWidget {
  const HoverLift({
    super.key,
    required this.child,
    this.lift = 6,
    this.enabled = true,
  });

  final Widget child;
  final double lift;
  final bool enabled;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !context.reduceMotion;
    final lifted = active && _hovered;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: active ? SystemMouseCursors.click : MouseCursor.defer,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, lifted ? -widget.lift : 0, 0),
        child: widget.child,
      ),
    );
  }
}

/// Anillo discontinuo que gira de forma continua, como los sellos de la web.
///
/// El giro es permanente y no mueve el layout: solo rota el `CustomPaint`
/// dentro de un `Stack` del mismo tamaño. Se detiene con movimiento reducido.
class DashedRing extends StatefulWidget {
  const DashedRing({
    super.key,
    this.size = 90,
    this.color = CravColors.red,
    this.strokeWidth = 2,
    this.duration = const Duration(seconds: 16),
    this.clockwise = true,
    this.child,
  });

  final double size;
  final Color color;
  final double strokeWidth;
  final Duration duration;
  final bool clockwise;
  final Widget? child;

  @override
  State<DashedRing> createState() => _DashedRingState();
}

class _DashedRingState extends State<DashedRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _controller
        ..stop()
        ..value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(DashedRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
      if (_controller.isAnimating) _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final direction = widget.clockwise ? 1 : -1;
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Transform.rotate(
                  angle: _controller.value * math.pi * 2 * direction,
                  child: CustomPaint(
                    painter: _DashedCirclePainter(
                      color: widget.color,
                      strokeWidth: widget.strokeWidth,
                    ),
                  ),
                ),
              ),
              ?child,
            ],
          ),
        );
      },
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color;
    final rect = Offset.zero & size;
    final inner = rect.deflate(size.width * 0.16);
    final path = Path()..addOval(inner);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + size.width * 0.032, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + size.width * 0.05;
      }
    }

    canvas.drawCircle(
      inner.center,
      inner.width * 0.36,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 0.8
        ..color = color.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
