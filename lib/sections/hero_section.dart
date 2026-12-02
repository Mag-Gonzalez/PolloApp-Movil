import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';
import '../widgets/crav_buttons.dart';
import '../widgets/crav_text.dart';
import '../widgets/pollo_animation.dart';
import '../widgets/responsive.dart';
import '../widgets/site_header.dart';

class HeroSection extends StatelessWidget {
  const HeroSection({
    super.key,
    required this.walkFacingRight,
    required this.videoActive,
    required this.onPlay,
  });

  final bool walkFacingRight;
  final bool videoActive;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final header = cravHeaderHeight(context);
    final horizontal = context.pagePadding;
    final topPadding = header + (compact ? 16.0 : 18.0);
    final bottomPadding = compact ? 24.0 : 44.0;
    final minHeight = math.max(
      0.0,
      compact
          ? viewportHeight - topPadding - bottomPadding
          : viewportHeight - header - 16,
    );
    final polloWidth = compact
        ? math.min(context.screenWidth * 0.56, 236.0)
        : context.fluid(240, 20, 310);

    final playButton = CravButton(
      label: 'Jugar en 8 bits',
      icon: Icons.videogame_asset,
      background: CravColors.mustard,
      foreground: CravColors.crav,
      onPressed: onPlay,
    );

    return Container(
      color: CravColors.beige,
      child: Stack(
        children: [
          Positioned(
            top: header + (compact ? 40 : 80),
            left: -context.screenWidth * 0.25,
            right: -context.screenWidth * 0.25,
            child: IgnorePointer(
              child: Container(
                height: compact ? 420 : 560,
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
          Padding(
            padding: EdgeInsets.fromLTRB(
              horizontal,
              topPadding,
              horizontal,
              bottomPadding,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: minHeight,
                  maxWidth: compact ? 460 : double.infinity,
                ),
                child: Column(
                  children: [
                    _HeroTitle(compact: compact),
                    if (!compact) ...[
                      const SizedBox(height: 8),
                      playButton,
                      const SizedBox(height: 8),
                    ],
                    _HeroPollo(
                      compact: compact,
                      width: polloWidth,
                      walkFacingRight: walkFacingRight,
                      videoActive: videoActive,
                    ),
                    SizedBox(height: compact ? 12 : 24),
                    _HeroCopy(compact: compact),
                    if (compact) ...[
                      const SizedBox(height: 16),
                      playButton,
                      const SizedBox(height: 10),
                      Icon(
                        Icons.keyboard_arrow_down,
                        color: CravColors.red,
                        size: 28,
                      ),
                    ],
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

class _HeroTitle extends StatelessWidget {
  const _HeroTitle({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Semantics(
        header: true,
        label: 'The Chicken',
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            ExcludeSemantics(
              child: Column(
                children: [
                  SizedBox(
                    width: context.screenWidth * 0.36,
                    child: const DisplayLine('The', fontSize: 110),
                  ),
                  SizedBox(
                    width: context.fluid(0, 88, 460),
                    child: const DisplayLine('Chicken', fontSize: 182),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              left: 0,
              child: StickerText(
                'Crispy\nFresh',
                fontSize: context.fluid(22, 7, 34),
                strokeWidth: 5,
              ),
            ),
            Positioned(
              top: 8,
              right: 0,
              child: StickerText(
                'Bold\nFlavor',
                fontSize: context.fluid(22, 7, 34),
                rotation: 0.1,
                strokeWidth: 5,
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 288,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: FittedBox(
              fit: BoxFit.contain,
              child: LayeredStrokedText(
                'The Chicken',
                style: CravTextStyles.display.copyWith(
                  fontSize: 260,
                  height: 0.76,
                  color: CravColors.red,
                ),
                strokeColor: CravColors.beige,
                strokeWidth: 19,
                fillColor: CravColors.red,
                shadowColor: CravColors.crav.withValues(alpha: 0.22),
                shadowOffset: const Offset(9, 11),
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 10,
            child: StickerText(
              'Crispy\nFresh',
              fontSize: 48,
              rotation: -0.1,
              strokeWidth: 6,
            ),
          ),
          Positioned(
            bottom: 8,
            right: 10,
            child: StickerText(
              'Bold\nFlavor',
              fontSize: 48,
              rotation: 0.1,
              strokeWidth: 6,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPollo extends StatelessWidget {
  const _HeroPollo({
    required this.compact,
    required this.width,
    required this.walkFacingRight,
    required this.videoActive,
  });

  final bool compact;
  final double width;
  final bool walkFacingRight;
  final bool videoActive;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? width * 1.43 : 510,
      child: Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: compact ? 2 : 8,
            child: IgnorePointer(
              child: FittedBox(
                fit: BoxFit.contain,
                child: StrokedText(
                  'Crav',
                  style: CravTextStyles.chunky.copyWith(
                    fontSize: 320,
                    height: 0.8,
                    color: CravColors.mustardDark,
                  ),
                  strokeColor: CravColors.beige,
                  strokeWidth: 13,
                  fillColor: CravColors.mustardDark,
                ),
              ),
            ),
          ),
          Positioned(
            // Compensa el margen transparente de los fotogramas en reposo.
            top: compact ? -width * 0.26 : 0,
            child: PolloAnimation(
              width: width,
              flip: !walkFacingRight,
              active: videoActive,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    const left =
        'Pechuga real, doce horas de marinado y una corteza de 11 especias que se escucha antes de la primera mordida.';
    const right =
        'Crujiente por fuera, jugoso por dentro. Sin atajos y sin conservantes.';

    if (compact) {
      return Column(
        children: [
          Text(left, textAlign: TextAlign.center, style: _style(context)),
          const SizedBox(height: 8),
          Text(right, textAlign: TextAlign.center, style: _style(context)),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Text(left, style: _style(context)),
            ),
          ),
        ),
        const SizedBox(width: 48),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Text(
                right,
                textAlign: TextAlign.right,
                style: _style(context),
              ),
            ),
          ),
        ),
      ],
    );
  }

  TextStyle _style(BuildContext context) {
    return CravTextStyles.body.copyWith(
      fontSize: context.isCompact ? 16 : 18,
      color: CravColors.ink,
      height: 1.15,
    );
  }
}
