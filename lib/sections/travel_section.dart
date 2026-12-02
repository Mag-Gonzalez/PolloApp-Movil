import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../data/crav_data.dart';
import '../theme/crav_theme.dart';
import '../widgets/crav_text.dart';
import '../widgets/decorations.dart';
import '../widgets/food_image.dart';
import '../widgets/responsive.dart';

class TravelSection extends StatelessWidget {
  const TravelSection({super.key, required this.routeProgress, this.routeKey});

  final ValueListenable<double> routeProgress;
  final Key? routeKey;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;

    return Container(
      color: CravColors.mustard,
      child: Column(
        children: [
          const TornDivider(color: CravColors.beige),
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.pagePadding,
              compact ? 34 : 42,
              context.pagePadding,
              compact ? 52 : 64,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Transform.rotate(
                      angle: -0.08,
                      child: StickerText(
                        'Take Away',
                        fillColor: CravColors.mustardDark,
                        strokeColor: CravColors.beige,
                        fontSize: context.fluid(28, 4.2, 46),
                        strokeWidth: 6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DisplayLine(
                      'Calidad que',
                      color: Colors.white,
                      strokeColor: CravColors.mustardDark,
                      strokeWidth: 9,
                      fontSize: 200,
                    ),
                    DisplayLine(
                      'viaja contigo',
                      color: Colors.white,
                      strokeColor: CravColors.mustardDark,
                      strokeWidth: 9,
                      fontSize: 200,
                    ),
                    SizedBox(height: compact ? 16 : 20),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Text(
                        'Recién frito, empaquetado al instante y sellado para conservar el crunch. Del aceite a tu puerta sin perder ni un grado de calor.',
                        style: CravTextStyles.body.copyWith(
                          fontSize: compact ? 16 : 18,
                          height: 1.2,
                          color: CravColors.ink,
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 26 : 34),
                    _DeliveryBoard(
                      compact: compact,
                      routeProgress: routeProgress,
                      routeKey: routeKey,
                    ),
                    SizedBox(height: compact ? 28 : 34),
                    const _DeliveryBadges(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryBoard extends StatelessWidget {
  const _DeliveryBoard({
    required this.compact,
    required this.routeProgress,
    required this.routeKey,
  });

  final bool compact;
  final ValueListenable<double> routeProgress;
  final Key? routeKey;

  @override
  Widget build(BuildContext context) {
    final wide = context.isWide;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cardWidth = wide
            ? math.min(width * 0.21, 260.0)
            : math.min(width * 0.67, 330.0);
        final cardHeight = cardWidth * (wide ? 0.94 : 0.80) + 82;
        final gap = compact ? 60.0 : 76.0;
        final cards = [
          for (var i = 0; i < deliveryStops.length; i++)
            Rect.fromLTWH(
              (width - cardWidth) *
                  (wide
                      ? const [0.02, 0.34, 0.65, 0.97][i]
                      : (i.isEven ? 0.04 : 0.94)),
              wide
                  ? const [28.0, 196.0, 48.0, 164.0][i]
                  : 16 + i * (cardHeight + gap),
              cardWidth,
              cardHeight,
            ),
        ];
        final height =
            cards.map((card) => card.bottom).reduce(math.max) +
            (wide ? 92 : 54);
        final path = Path();
        if (wide) {
          path
            ..moveTo(width * 0.94, height * 0.17)
            ..cubicTo(
              width * 0.73,
              height * 0.42,
              width * 0.24,
              -height * 0.12,
              width * 0.09,
              height * 0.29,
            )
            ..cubicTo(
              -width * 0.11,
              height * 0.84,
              width * 0.22,
              height * 1.01,
              width * 0.49,
              height * 0.78,
            )
            ..cubicTo(
              width * 0.65,
              height * 0.64,
              width * 0.83,
              height * 0.52,
              width * 0.94,
              height * 0.89,
            );
        } else {
          var from = Offset(width * 0.82, 8);
          path.moveTo(from.dx, from.dy);
          for (var i = 0; i < cards.length; i++) {
            final to = Offset(
              width * (i.isEven ? 0.18 : 0.82),
              cards[i].bottom + gap / 2,
            );
            final midY = (from.dy + to.dy) / 2;
            path.cubicTo(from.dx, midY, to.dx, midY, to.dx, to.dy);
            from = to;
          }
        }

        return SizedBox(
          key: routeKey,
          width: width,
          height: height,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: RouteMap(
                      progress: routeProgress,
                      path: path,
                      scale: wide ? 2.3 : 1.32,
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < cards.length; i++)
                Positioned.fromRect(
                  rect: cards[i],
                  child: _StopCard(
                    stop: deliveryStops[i],
                    compact: compact,
                    tilt: i.isEven ? -0.045 : 0.045,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _StopCard extends StatefulWidget {
  const _StopCard({required this.stop, required this.compact, this.tilt = 0});

  final DeliveryStop stop;
  final bool compact;
  final double tilt;

  @override
  State<_StopCard> createState() => _StopCardState();
}

class _StopCardState extends State<_StopCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final stop = widget.stop;
    final interactive = !widget.compact && !context.reduceMotion;
    final angle = interactive && _hovered ? 0.0 : widget.tilt;

    return Semantics(
      label: '${stop.city}. ${stop.eta}.',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(
            0,
            interactive && _hovered ? -7 : 0,
            0,
          )..multiply(Matrix4.rotationZ(angle)),
          transformAlignment: Alignment.center,
          padding: EdgeInsets.all(widget.compact ? 12 : 16),
          decoration: BoxDecoration(
            color: stop.background,
            borderRadius: BorderRadius.circular(widget.compact ? 16 : 20),
            border: Border.all(
              color: CravColors.crav,
              width: widget.compact ? 2.4 : 3,
            ),
            boxShadow: hardShadow(
              dx: widget.compact ? 5 : 7,
              dy: widget.compact ? 5 : 7,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    stop.code,
                    style: CravTextStyles.display.copyWith(
                      fontSize: widget.compact ? 9.5 : 12,
                      letterSpacing: 1.4,
                      color: stop.foreground.withValues(alpha: 0.75),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '˝',
                    style: CravTextStyles.chunky.copyWith(
                      fontSize: widget.compact ? 22 : 30,
                      height: 0.7,
                      color: stop.foreground.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Expanded(child: FoodImage(asset: stop.image, radius: 10)),
              const SizedBox(height: 9),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  stop.city,
                  style: CravTextStyles.display.copyWith(
                    fontSize: widget.compact ? 49 : 40,
                    height: 0.8,
                    color: stop.foreground,
                  ),
                ),
              ),
              SizedBox(height: widget.compact ? 3 : 5),
              Row(
                children: [
                  Icon(
                    Icons.place_outlined,
                    size: widget.compact ? 11 : 13,
                    color: stop.foreground,
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      stop.eta.toUpperCase(),
                      style: CravTextStyles.label.copyWith(
                        fontSize: widget.compact ? 10 : 11,
                        color: stop.foreground.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeliveryBadges extends StatelessWidget {
  const _DeliveryBadges();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: context.isCompact ? 14 : 26,
      runSpacing: 10,
      children: [
        for (final badge in deliveryBadges)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: CravColors.red,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                badge.toUpperCase(),
                style: CravTextStyles.chunky.copyWith(
                  fontSize: context.isCompact ? 13 : 15,
                  color: CravColors.crav,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
