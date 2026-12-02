import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';
import '../widgets/crav_buttons.dart';
import '../widgets/crav_text.dart';
import '../widgets/decorations.dart';
import '../widgets/pollo_animation.dart';
import '../widgets/responsive.dart';

class CtaSection extends StatelessWidget {
  const CtaSection({
    super.key,
    required this.onOrder,
    required this.walkFacingRight,
    required this.videoActive,
  });

  final VoidCallback onOrder;
  final bool walkFacingRight;
  final bool videoActive;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;

    return Container(
      color: CravColors.beige,
      child: Column(
        children: [
          const TornDivider(color: CravColors.mustard),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.pagePadding,
              vertical: compact ? 40 : 64,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1400),
                child: compact
                    ? Column(
                        children: [
                          _CtaCopy(compact: true, onOrder: onOrder),
                          const SizedBox(height: 30),
                          _CtaScene(
                            walkFacingRight: walkFacingRight,
                            videoActive: videoActive,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            flex: 10,
                            child: _CtaCopy(compact: false, onOrder: onOrder),
                          ),
                          const SizedBox(width: 48),
                          Expanded(
                            flex: 9,
                            child: _CtaScene(
                              walkFacingRight: walkFacingRight,
                              videoActive: videoActive,
                            ),
                          ),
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

class _CtaCopy extends StatelessWidget {
  const _CtaCopy({required this.compact, required this.onOrder});

  final bool compact;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Transform.rotate(
          angle: -0.08,
          child: StickerText(
            'Feel it',
            fillColor: CravColors.red,
            strokeColor: CravColors.beige,
            fontSize: compact ? 30 : 42,
            strokeWidth: 6,
          ),
        ),
        const SizedBox(height: 4),
        DisplayLine('Siente', fontSize: 190, strokeWidth: 9),
        const _CrunchLine(),
        SizedBox(height: compact ? 18 : 22),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: Text(
            'El pollo que te sigue por toda la página ya está en la freidora. Pide tu combo y siente cómo cruje antes de la primera mordida.',
            textAlign: compact ? TextAlign.center : TextAlign.left,
            style: CravTextStyles.body.copyWith(
              fontSize: compact ? 16 : 18,
              height: 1.2,
              color: CravColors.ink,
            ),
          ),
        ),
        SizedBox(height: compact ? 24 : 28),
        Wrap(
          alignment: compact ? WrapAlignment.center : WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 18,
          runSpacing: 12,
          children: [
            CravButton(
              label: 'Pedir ahora',
              icon: Icons.shopping_bag_outlined,
              fontSize: compact ? 18 : 20,
              onPressed: onOrder,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, size: 17, color: CravColors.mustardDark),
                const SizedBox(width: 5),
                Text(
                  'ENVÍO EN 30 MIN · NAVARRA',
                  style: CravTextStyles.label.copyWith(
                    fontSize: compact ? 11.5 : 13,
                    color: CravColors.crav,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _CrunchLine extends StatelessWidget {
  const _CrunchLine();

  @override
  Widget build(BuildContext context) {
    final baseStyle = CravTextStyles.display.copyWith(
      fontSize: 190,
      height: 0.82,
      color: CravColors.red,
    );

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('el ', style: baseStyle),
          StrokedText(
            'crunch',
            style: baseStyle,
            strokeColor: CravColors.red,
            strokeWidth: 5,
            fillColor: CravColors.beige,
          ),
        ],
      ),
    );
  }
}

class _CtaScene extends StatelessWidget {
  const _CtaScene({required this.walkFacingRight, required this.videoActive});

  final bool walkFacingRight;
  final bool videoActive;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : context.screenWidth;
        final cardWidth = math.min(available * 0.84, 370.0);
        final polloWidth = cardWidth - 32;
        final cardHeight = polloWidth * 1.409 + 120;
        final sceneHeight = cardHeight + 40;

        return SizedBox(
          height: sceneHeight,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          CravColors.mustard.withValues(alpha: 0.38),
                          CravColors.mustard.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: BurstPainter(
                      color: CravColors.red.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ),
              Transform.rotate(
                angle: -0.03,
                child: Container(
                  width: cardWidth,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: CravColors.cream,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: CravColors.crav, width: 3),
                    boxShadow: hardShadow(dx: 9, dy: 9),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 15,
                            color: CravColors.red,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'CRUNCH CLUB',
                            style: CravTextStyles.label.copyWith(
                              fontSize: 15,
                              color: CravColors.red,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'EST. 1997',
                            style: CravTextStyles.display.copyWith(
                              fontSize: 10,
                              color: CravColors.crav.withValues(alpha: 0.62),
                              letterSpacing: 1.3,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      PolloAnimation(
                        width: polloWidth,
                        flip: !walkFacingRight,
                        active: videoActive,
                        floating: false,
                        semanticLabel: 'Pollo animado de Crunch Club',
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '100% PECHUGA',
                                  style: CravTextStyles.label.copyWith(
                                    fontSize: 16,
                                    color: CravColors.crav,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                                Text(
                                  'Sin conservantes · Frito al momento',
                                  style: CravTextStyles.body.copyWith(
                                    fontSize: 10.5,
                                    color: CravColors.crav.withValues(
                                      alpha: 0.68,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '✦',
                            style: CravTextStyles.display.copyWith(
                              fontSize: 20,
                              color: CravColors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: 92,
                child: IgnorePointer(
                  child: StickerText(
                    'Crispy\nfresh',
                    fillColor: CravColors.mustard,
                    strokeColor: CravColors.crav,
                    fontSize: 18,
                    strokeWidth: 4,
                    rotation: 0.14,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                bottom: 0,
                child: Transform.rotate(
                  angle: -0.07,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: CravColors.mustard,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: CravColors.crav, width: 2.4),
                      boxShadow: hardShadow(dx: 5, dy: 5),
                    ),
                    child: Text(
                      'Desde 8,90 €',
                      style: CravTextStyles.display.copyWith(
                        fontSize: 17,
                        color: CravColors.crav,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
