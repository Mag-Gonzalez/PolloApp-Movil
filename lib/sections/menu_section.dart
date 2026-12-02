import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/crav_data.dart';
import '../theme/crav_theme.dart';
import '../widgets/crav_buttons.dart';
import '../widgets/crav_text.dart';
import '../widgets/food_image.dart';
import '../widgets/responsive.dart';

class MenuSection extends StatelessWidget {
  const MenuSection({super.key, required this.onOrder});

  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final horizontal = context.pagePadding;

    return Container(
      color: CravColors.beige,
      padding: EdgeInsets.only(top: context.sectionSpacing),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontal),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: Column(
                children: [
                  Transform.rotate(
                    angle: -0.07,
                    child: StickerText(
                      'Top Crunch',
                      fillColor: CravColors.red,
                      strokeColor: CravColors.beige,
                      fontSize: context.fluid(28, 4.2, 46),
                      strokeWidth: 6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DisplayLine('Jugoso', fontSize: 214, strokeWidth: 10),
                  const SizedBox(height: 2),
                  DisplayLine('Crujiente', fontSize: 214, strokeWidth: 10),
                  const SizedBox(height: 2),
                  DisplayLine('Fully Loaded', fontSize: 214, strokeWidth: 10),
                  SizedBox(height: compact ? 22 : 28),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: Text(
                      'CRAV CHICKEN vuelve más fuerte que nunca. Respetamos nuestras raíces y servimos el pollo frito definitivo: dorado, jugoso y hecho al momento.',
                      textAlign: TextAlign.center,
                      style: CravTextStyles.body.copyWith(
                        fontSize: compact ? 16 : 19,
                        height: 1.2,
                        color: CravColors.ink,
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 22 : 26),
                  CravButton(
                    label: 'Ordenar ahora',
                    icon: Icons.shopping_bag_outlined,
                    fontSize: compact ? 18 : 21,
                    onPressed: onOrder,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: compact ? 34 : 46),
          _MenuHighlights(compact: compact),
          SizedBox(height: compact ? 48 : 64),
          const _ExperiencePanel(),
        ],
      ),
    );
  }
}

class _MenuHighlights extends StatelessWidget {
  const _MenuHighlights({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      final cardWidth = math.min(context.screenWidth * 0.68, 270.0);
      return SizedBox(
        height: cardWidth * 1.25 + 12,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding),
          itemCount: menuHighlights.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (context, index) {
            return SizedBox(
              width: cardWidth,
              child: _MenuCard(
                item: menuHighlights[index],
                tilt: 0,
                compact: true,
              ),
            );
          },
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.pagePadding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1450),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < menuHighlights.length; i++) ...[
                if (i > 0) const SizedBox(width: 20),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: AspectRatio(
                      aspectRatio: 4 / 5,
                      child: _MenuCard(
                        item: menuHighlights[i],
                        tilt: menuHighlights[i].tilt,
                        compact: false,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuCard extends StatefulWidget {
  const _MenuCard({
    required this.item,
    required this.tilt,
    required this.compact,
  });

  final MenuHighlight item;
  final double tilt;
  final bool compact;

  @override
  State<_MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<_MenuCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final compact = widget.compact;
    final interactive = !compact && !context.reduceMotion;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.all(compact ? 18 : 24),
      decoration: BoxDecoration(
        color: item.background,
        borderRadius: BorderRadius.circular(compact ? 24 : 26),
        border: Border.all(color: CravColors.crav, width: compact ? 3 : 4),
        boxShadow: hardShadow(dx: compact ? 6 : 9, dy: compact ? 6 : 9),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DashedRing(
                    size: compact ? 68 : context.fluid(62, 6.6, 92),
                    color: item.foreground,
                    strokeWidth: 1.8,
                    clockwise: item.tilt.isNegative,
                    child: Icon(
                      item.icon,
                      size: compact ? 32 : context.fluid(28, 3.1, 44),
                      color: item.foreground,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Spacer(),
                  Flexible(
                    flex: 3,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Transform.rotate(
                        angle: 0.14,
                        child: Text(
                          'CRUNCH!',
                          style: CravTextStyles.chunky.copyWith(
                            fontSize: compact ? 11 : 14,
                            color: item.foreground.withValues(alpha: 0.72),
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 10 : 12),
              Expanded(
                child: FoodImage(
                  asset: item.image,
                  radius: compact ? 14 : 18,
                  semanticLabel: '${item.title} de CRAV CHICKEN',
                ),
              ),
              SizedBox(height: compact ? 10 : 12),
              Text(
                item.title.toUpperCase(),
                style: CravTextStyles.display.copyWith(
                  fontSize: compact ? 27 : context.fluid(30, 2.1, 40),
                  height: 0.9,
                  color: item.foreground,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.detail.toUpperCase(),
                style: CravTextStyles.label.copyWith(
                  fontSize: compact ? 11 : context.fluid(12, 1.05, 16),
                  height: 1.05,
                  color: item.foreground.withValues(alpha: 0.82),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Transform.rotate(
      angle: interactive ? widget.tilt : 0,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(
            0,
            _hovered && interactive ? -8 : 0,
            0,
          ),
          child: card,
        ),
      ),
    );
  }
}

class _ExperiencePanel extends StatelessWidget {
  const _ExperiencePanel();

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final horizontal = context.pagePadding;

    return Container(
      width: double.infinity,
      color: CravColors.red,
      padding: EdgeInsets.symmetric(
        horizontal: horizontal,
        vertical: compact ? 56 : 82,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              Text(
                'THE EXPERIENCE',
                style: CravTextStyles.chunky.copyWith(
                  fontSize: compact ? 20 : 26,
                  color: CravColors.beige,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Pollo que',
                  style: CravTextStyles.display.copyWith(
                    fontSize: 160,
                    height: 0.8,
                    color: CravColors.beige,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'se siente bien',
                  style: CravTextStyles.display.copyWith(
                    fontSize: 160,
                    height: 0.8,
                    color: CravColors.beige,
                  ),
                ),
              ),
              SizedBox(height: compact ? 18 : 22),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Text(
                  'Frito para los valientes, hecho para los hambrientos. Cada borde crujiente y cada capa jugosa mandan.',
                  textAlign: TextAlign.center,
                  style: CravTextStyles.body.copyWith(
                    fontSize: compact ? 16 : 19,
                    height: 1.2,
                    color: CravColors.beige.withValues(alpha: 0.88),
                  ),
                ),
              ),
              SizedBox(height: compact ? 34 : 48),
              Row(
                children: [
                  for (final stat in experienceStats)
                    Expanded(
                      child: _StatBlock(stat: stat, compact: compact),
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

class _StatBlock extends StatelessWidget {
  const _StatBlock({required this.stat, required this.compact});

  final ExperienceStat stat;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            stat.value,
            style: CravTextStyles.display.copyWith(
              fontSize: compact ? 58 : 118,
              height: 0.8,
              color: CravColors.beige,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          stat.label.toUpperCase(),
          textAlign: TextAlign.center,
          style: CravTextStyles.label.copyWith(
            fontSize: compact ? 11 : 15,
            color: CravColors.beige.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}
