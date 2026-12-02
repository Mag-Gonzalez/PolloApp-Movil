import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/crav_data.dart';
import '../theme/crav_theme.dart';
import '../widgets/crav_text.dart';
import '../widgets/decorations.dart';
import '../widgets/responsive.dart';

class SandwichSection extends StatefulWidget {
  const SandwichSection({super.key, required this.active});

  final bool active;

  @override
  State<SandwichSection> createState() => _SandwichSectionState();
}

class _SandwichSectionState extends State<SandwichSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _controller.value = 1;
    } else if (widget.active && !_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(SandwichSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active && !context.reduceMotion) {
      _started = true;
      _controller.forward();
    }
  }

  void _replay() {
    if (context.reduceMotion) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;

    return Container(
      color: CravColors.crav,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              top: -120,
              left: -100,
              child: IgnorePointer(
                child: _Glow(color: CravColors.red, size: 360),
              ),
            ),
            Positioned(
              bottom: -160,
              right: -120,
              child: IgnorePointer(
                child: _Glow(color: CravColors.mustard, size: 420),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.pagePadding,
                vertical: compact ? 68 : 88,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: compact
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SandwichCopy(compact: true, showList: false),
                            const SizedBox(height: 26),
                            Center(
                              child: _SandwichStage(
                                controller: _controller,
                                onTap: _replay,
                                size: math.min(context.screenWidth - 64, 340),
                              ),
                            ),
                            const SizedBox(height: 30),
                            const _LayerList(compact: true),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 9,
                              child: _SandwichCopy(
                                compact: false,
                                showList: true,
                              ),
                            ),
                            const SizedBox(width: 44),
                            Expanded(
                              flex: 11,
                              child: Center(
                                child: _SandwichStage(
                                  controller: _controller,
                                  onTap: _replay,
                                  size: context.fluid(360, 34, 520),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.2), color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

class _SandwichCopy extends StatelessWidget {
  const _SandwichCopy({required this.compact, required this.showList});

  final bool compact;
  final bool showList;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Transform.rotate(
          angle: compact ? -0.04 : -0.08,
          child: StickerText(
            'A story in every bite',
            fillColor: CravColors.mustard,
            strokeColor: CravColors.crav,
            fontSize: compact ? 24 : context.fluid(28, 2.4, 38),
            strokeWidth: 6,
            rotation: 0,
          ),
        ),
        const SizedBox(height: 8),
        DisplayLine(
          'Capa',
          color: CravColors.beige,
          strokeColor: CravColors.crav,
          strokeWidth: 8,
          shadowColor: CravColors.red,
          shadowOffset: const Offset(6, 6),
          fontSize: 180,
        ),
        const SizedBox(height: 2),
        DisplayLine(
          'por capa',
          color: CravColors.beige,
          strokeColor: CravColors.crav,
          strokeWidth: 8,
          shadowColor: CravColors.red,
          shadowOffset: const Offset(6, 6),
          fontSize: 180,
        ),
        SizedBox(height: compact ? 16 : 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Text(
            'Desliza y mira cómo se arma nuestro sándwich de pollo. Cada capa tiene una razón de existir y ninguna se puede saltar.',
            textAlign: compact ? TextAlign.center : TextAlign.left,
            style: CravTextStyles.body.copyWith(
              fontSize: compact ? 15.5 : 17,
              height: 1.22,
              color: CravColors.beige.withValues(alpha: 0.86),
            ),
          ),
        ),
        if (showList) ...[
          const SizedBox(height: 22),
          const _LayerList(compact: false),
        ],
      ],
    );
  }
}

class _LayerList extends StatelessWidget {
  const _LayerList({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 470),
      child: Column(
        children: [
          for (final layer in sandwichLayers)
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: compact ? 6 : 7),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: CravColors.beige.withValues(alpha: 0.15),
                  ),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Container(
                      width: compact ? 8 : 10,
                      height: compact ? 8 : 10,
                      decoration: BoxDecoration(
                        color: layer.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '/${layer.index}  ',
                                style: CravTextStyles.display.copyWith(
                                  fontSize: compact ? 9.5 : 10.5,
                                  color: CravColors.mustard.withValues(
                                    alpha: 0.8,
                                  ),
                                  letterSpacing: 1.2,
                                ),
                              ),
                              TextSpan(
                                text: layer.name.toUpperCase(),
                                style: CravTextStyles.display.copyWith(
                                  fontSize: compact ? 16.5 : 18,
                                  height: 1,
                                  color: CravColors.beige,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          layer.detail,
                          style: CravTextStyles.body.copyWith(
                            fontSize: compact ? 12.5 : 13.5,
                            height: 1.15,
                            color: CravColors.beige.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SandwichStage extends StatelessWidget {
  const _SandwichStage({
    required this.controller,
    required this.onTap,
    required this.size,
  });

  final AnimationController controller;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final height = size * 0.95;

    return Semantics(
      button: true,
      label: 'Sándwich de pollo CRAV CHICKEN. Toca para volver a montarlo capa por capa.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: const DashedPlatePainter()),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Transform.rotate(
                      angle: -0.14,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'CRUNCH',
                          style: CravTextStyles.chunky.copyWith(
                            fontSize: 130,
                            height: 0.9,
                            color: CravColors.mustard.withValues(alpha: 0.1),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SandwichLayer(
                    controller: controller,
                    start: 0.36,
                    end: 0.9,
                    offsetY: -78,
                    rotation: 0.09,
                    child: _Bun(size: size, top: true),
                  ),
                  const SizedBox(height: 1),
                  _SandwichLayer(
                    controller: controller,
                    start: 0.26,
                    end: 0.8,
                    offsetY: 42,
                    child: _Sauce(size: size),
                  ),
                  const SizedBox(height: 1),
                  _SandwichLayer(
                    controller: controller,
                    start: 0.16,
                    end: 0.72,
                    offsetY: 40,
                    child: _Chicken(size: size),
                  ),
                  const SizedBox(height: 1),
                  _SandwichLayer(
                    controller: controller,
                    start: 0.08,
                    end: 0.62,
                    offsetY: 50,
                    rotation: -0.06,
                    child: _Pickles(size: size),
                  ),
                  const SizedBox(height: 1),
                  _SandwichLayer(
                    controller: controller,
                    start: 0,
                    end: 0.52,
                    offsetY: 70,
                    rotation: -0.04,
                    child: _Bun(size: size, top: false),
                  ),
                ],
              ),
              Positioned(
                right: 0,
                top: height * 0.1,
                child: Transform.rotate(
                  angle: 0.05,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: CravColors.mustard,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: CravColors.crav, width: 2),
                      boxShadow: hardShadow(dx: 4, dy: 4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 13,
                          color: CravColors.crav,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '11 ESPECIAS',
                          style: CravTextStyles.label.copyWith(
                            fontSize: 10,
                            color: CravColors.crav,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 2,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.touch_app_outlined,
                      size: 15,
                      color: CravColors.beige.withValues(alpha: 0.72),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'TOCA PARA MONTAR',
                      style: CravTextStyles.label.copyWith(
                        fontSize: 10,
                        color: CravColors.beige.withValues(alpha: 0.72),
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SandwichLayer extends StatelessWidget {
  const _SandwichLayer({
    required this.controller,
    required this.start,
    required this.end,
    required this.offsetY,
    required this.child,
    this.rotation = 0,
  });

  final AnimationController controller;
  final double start;
  final double end;
  final double offsetY;
  final double rotation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final raw = ((controller.value - start) / (end - start)).clamp(
          0.0,
          1.0,
        );
        final t = Curves.easeOutCubic.transform(raw);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, offsetY * (1 - t)),
            child: Transform.rotate(angle: rotation * (1 - t), child: child),
          ),
        );
      },
      child: child,
    );
  }
}

class _Bun extends StatelessWidget {
  const _Bun({required this.size, required this.top});

  final double size;
  final bool top;

  @override
  Widget build(BuildContext context) {
    final width = size * (top ? 0.72 : 0.78);
    final height = size * (top ? 0.2 : 0.13);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD98543), CravColors.bun],
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(top ? height * 0.95 : 8),
          topRight: Radius.circular(top ? height * 0.95 : 8),
          bottomLeft: Radius.circular(top ? 8 : height * 0.95),
          bottomRight: Radius.circular(top ? 8 : height * 0.95),
        ),
        border: Border.all(
          color: CravColors.crav.withValues(alpha: 0.3),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            offset: const Offset(0, 3),
            blurRadius: 4,
          ),
        ],
      ),
      child: top ? CustomPaint(painter: _SesamePainter()) : null,
    );
  }
}

class _Sauce extends StatelessWidget {
  const _Sauce({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * 0.82,
      height: size * 0.055,
      decoration: BoxDecoration(
        color: CravColors.red,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: CravColors.crav.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
    );
  }
}

class _Chicken extends StatelessWidget {
  const _Chicken({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * 0.9,
      height: size * 0.19,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFC66B), CravColors.chicken],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF9F5A16), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            offset: const Offset(0, 3),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }
}

class _Pickles extends StatelessWidget {
  const _Pickles({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * 0.8,
      height: size * 0.07,
      padding: EdgeInsets.symmetric(horizontal: size * 0.04),
      decoration: BoxDecoration(
        color: CravColors.leaf,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: const Color(0xFF3E6D04), width: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var i = 0; i < 5; i++)
            Container(
              width: size * 0.035,
              height: size * 0.035,
              decoration: BoxDecoration(
                color: const Color(0xFFA5E35C).withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

class _SesamePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = CravColors.beige;
    final seeds = [
      const Offset(0.28, 0.32),
      const Offset(0.44, 0.22),
      const Offset(0.6, 0.33),
      const Offset(0.36, 0.52),
      const Offset(0.54, 0.55),
      const Offset(0.7, 0.5),
      const Offset(0.22, 0.6),
      const Offset(0.78, 0.38),
    ];
    for (final seed in seeds) {
      canvas.save();
      canvas.translate(seed.dx * size.width, seed.dy * size.height);
      canvas.rotate(-0.35);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: size.width * 0.035,
          height: size.width * 0.018,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SesamePainter oldDelegate) => false;
}
