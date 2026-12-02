import 'package:material_ui/material_ui.dart';

import '../data/crav_data.dart';
import '../theme/crav_theme.dart';
import '../widgets/crav_text.dart';
import '../widgets/responsive.dart';

class IngredientsSection extends StatelessWidget {
  const IngredientsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final horizontal = context.pagePadding;

    return Container(
      color: CravColors.beige,
      padding: EdgeInsets.symmetric(vertical: context.sectionSpacing),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontal),
            child: _QualityHeader(compact: compact),
          ),
          SizedBox(height: compact ? 38 : 56),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontal),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1450),
                child: _FeatureGrid(compact: compact),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QualityHeader extends StatelessWidget {
  const _QualityHeader({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: -0.1,
          child: StickerText(
            'Pure Quality',
            fillColor: CravColors.red,
            strokeColor: CravColors.beige,
            fontSize: context.fluid(28, 4, 44),
            strokeWidth: 6,
          ),
        ),
        const SizedBox(height: 6),
        DisplayLine('Cada capa', fontSize: 196, strokeWidth: 9),
        DisplayLine('Llena de', fontSize: 196, strokeWidth: 9),
        DisplayLine('Sabor', fontSize: 196, strokeWidth: 9),
        DisplayLine('Crujiente', fontSize: 196, strokeWidth: 9),
      ],
    );

    if (!context.isWide) {
      return Column(
        children: [
          heading,
          const SizedBox(height: 22),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final ingredient in ingredients)
                _IngredientChip(ingredient: ingredient),
            ],
          ),
        ],
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 600),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 120),
            child: heading,
          ),
          Positioned(
            left: 0,
            top: 64,
            child: _IngredientGlyph(ingredient: ingredients[0]),
          ),
          Positioned(
            right: 4,
            top: 108,
            child: _IngredientGlyph(ingredient: ingredients[1]),
          ),
          Positioned(
            left: 48,
            bottom: 12,
            child: _IngredientGlyph(ingredient: ingredients[2]),
          ),
          Positioned(
            right: 38,
            bottom: 26,
            child: _IngredientGlyph(ingredient: ingredients[3]),
          ),
        ],
      ),
    );
  }
}

class _IngredientGlyph extends StatefulWidget {
  const _IngredientGlyph({required this.ingredient});

  final IngredientInfo ingredient;

  @override
  State<_IngredientGlyph> createState() => _IngredientGlyphState();
}

class _IngredientGlyphState extends State<_IngredientGlyph> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ingrediente: ${widget.ingredient.label}',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -7 : 0, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DashedRing(
                size: 118,
                color: CravColors.red,
                strokeWidth: 2,
                duration: const Duration(seconds: 22),
                clockwise: false,
                child: Icon(
                  widget.ingredient.icon,
                  size: 46,
                  color: CravColors.red,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.ingredient.label.toUpperCase(),
                style: CravTextStyles.chunky.copyWith(
                  fontSize: 13,
                  color: CravColors.crav.withValues(alpha: 0.7),
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IngredientChip extends StatelessWidget {
  const _IngredientChip({required this.ingredient});

  final IngredientInfo ingredient;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: CravColors.cream.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: CravColors.crav.withValues(alpha: 0.18),
          width: 1.4,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ingredient.icon, size: 17, color: CravColors.red),
          const SizedBox(width: 6),
          Text(
            ingredient.label.toUpperCase(),
            style: CravTextStyles.chunky.copyWith(
              fontSize: 11,
              color: CravColors.crav.withValues(alpha: 0.78),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Column(
        children: [
          for (var i = 0; i < qualityFeatures.length; i++) ...[
            if (i > 0) const SizedBox(height: 26),
            Align(
              alignment: i.isEven
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.89,
                child: _FeatureCard(feature: qualityFeatures[i], compact: true),
              ),
            ),
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < qualityFeatures.length; i++) ...[
          if (i > 0) const SizedBox(width: 18),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: i.isOdd ? 36 : 0),
              child: _FeatureCard(feature: qualityFeatures[i], compact: false),
            ),
          ),
        ],
      ],
    );
  }
}

class _FeatureCard extends StatefulWidget {
  const _FeatureCard({required this.feature, required this.compact});

  final QualityFeature feature;
  final bool compact;

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final feature = widget.feature;
    final compact = widget.compact;
    final interactive = !compact && !context.reduceMotion;
    final lifted = interactive && _hovered;

    return Semantics(
      label: '${feature.title}: ${feature.value}. ${feature.description}',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, lifted ? -8 : 0, 0),
          padding: EdgeInsets.all(compact ? 22 : 28),
          decoration: BoxDecoration(
            color: CravColors.cream.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(compact ? 22 : 26),
            border: Border.all(
              color: CravColors.crav.withValues(alpha: 0.18),
              width: compact ? 2 : 2.4,
            ),
            boxShadow: hardShadow(
              color: CravColors.crav.withValues(alpha: lifted ? 0.2 : 0.12),
              dx: compact ? 6 : 9,
              dy: compact ? 6 : 9,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DashedRing(
                    size: compact ? 60 : 78,
                    color: CravColors.red,
                    strokeWidth: 1.6,
                    duration: const Duration(seconds: 18),
                    clockwise: (int.tryParse(feature.index) ?? 0).isEven,
                    child: Icon(
                      feature.icon,
                      size: compact ? 27 : 34,
                      color: CravColors.red,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '/${feature.index}',
                    style: CravTextStyles.display.copyWith(
                      fontSize: compact ? 12 : 13,
                      color: CravColors.crav.withValues(alpha: 0.42),
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 20 : 28),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  feature.value,
                  style: CravTextStyles.display.copyWith(
                    fontSize: compact ? 68 : 92,
                    height: 0.8,
                    color: CravColors.red,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                feature.title.toUpperCase(),
                style: CravTextStyles.display.copyWith(
                  fontSize: compact ? 25 : 30,
                  height: 0.9,
                  color: CravColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                feature.description,
                style: CravTextStyles.body.copyWith(
                  fontSize: compact ? 15 : 16,
                  height: 1.18,
                  color: CravColors.ink.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
