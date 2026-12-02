import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/crav_data.dart';
import '../state/cart_model.dart';
import '../theme/crav_theme.dart';
import 'crav_buttons.dart';
import 'responsive.dart';

const _headerLinks = [
  CravSection.hero,
  CravSection.menu,
  CravSection.spices,
  CravSection.contact,
];

double cravHeaderHeight(BuildContext context) {
  final base = context.isCompact ? 64.0 : 84.0;
  return MediaQuery.paddingOf(context).top + base;
}

class SiteHeader extends StatelessWidget {
  const SiteHeader({
    super.key,
    required this.cart,
    required this.onNavigate,
    required this.onOrder,
    required this.onOpenMenu,
  });

  final CartModel cart;
  final ValueChanged<CravSection> onNavigate;
  final VoidCallback onOrder;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final wide = context.isWide;
    final contentHeight = compact ? 64.0 : 84.0;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: CravColors.beige.withValues(alpha: 0.95),
          border: Border(
            bottom: BorderSide(color: CravColors.ink.withValues(alpha: 0.1)),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: contentHeight,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.isCompact ? 16 : context.pagePadding,
              ),
              child: Row(
                children: [
                  _CravLogo(
                    onTap: () => onNavigate(CravSection.hero),
                    fontSize: compact ? 21 : 26,
                  ),
                  const Spacer(),
                  if (wide) ...[
                    for (final section in _headerLinks) ...[
                      CravNavLink(
                        label: section.label,
                        fontSize: 16,
                        onTap: () => onNavigate(section),
                      ),
                      const SizedBox(width: 28),
                    ],
                    const SizedBox(width: 8),
                    Text(
                      'EST. 1997 — NAVARRA, ESPAÑA',
                      style: CravTextStyles.display.copyWith(
                        fontSize: 13,
                        color: CravColors.ink.withValues(alpha: 0.65),
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(width: 26),
                  ],
                  AnimatedBuilder(
                    animation: cart,
                    builder: (context, _) {
                      final count = cart.totalItems;
                      return CravButton(
                        label: count > 0 ? 'Ordenar ($count)' : 'Ordenar',
                        icon: Icons.shopping_bag_outlined,
                        fontSize: compact ? 15 : 17,
                        onPressed: onOrder,
                      );
                    },
                  ),
                  if (!wide) ...[
                    const SizedBox(width: 12),
                    Semantics(
                      button: true,
                      label: 'Abrir menú de navegación',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onOpenMenu,
                        child: Container(
                          width: compact ? 40 : 44,
                          height: compact ? 40 : 44,
                          decoration: BoxDecoration(
                            color: CravColors.mustard,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: CravColors.crav,
                              width: 2.2,
                            ),
                          ),
                          child: const Icon(
                            Icons.menu,
                            color: CravColors.crav,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CravDrawer extends StatelessWidget {
  const CravDrawer({
    super.key,
    required this.cart,
    required this.onNavigate,
    required this.onOrder,
  });

  final CartModel cart;
  final ValueChanged<CravSection> onNavigate;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final width = math.min(context.screenWidth * 0.86, 360.0);
    final sections = CravSection.values;

    return Drawer(
      width: width,
      backgroundColor: CravColors.beige,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(26)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _CravLogo(
                    onTap: () {
                      Navigator.of(context).pop();
                      onNavigate(CravSection.hero);
                    },
                    fontSize: 25,
                  ),
                  const Spacer(),
                  Semantics(
                    button: true,
                    label: 'Cerrar menú',
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: CravColors.crav),
                      style: IconButton.styleFrom(
                        backgroundColor: CravColors.cream,
                        side: const BorderSide(
                          color: CravColors.crav,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              for (var i = 0; i < sections.length; i++)
                _DrawerLink(
                  index: i + 1,
                  section: sections[i],
                  onTap: () {
                    Navigator.of(context).pop();
                    onNavigate(sections[i]);
                  },
                ),
              const SizedBox(height: 24),
              AnimatedBuilder(
                animation: cart,
                builder: (context, _) => CravButton(
                  label: cart.totalItems > 0
                      ? 'Ordenar (${cart.totalItems})'
                      : 'Ordenar ahora',
                  icon: Icons.shopping_bag_outlined,
                  fontSize: 19,
                  expand: true,
                  onPressed: () {
                    Navigator.of(context).pop();
                    onOrder();
                  },
                ),
              ),
              const SizedBox(height: 26),
              Text(
                'EST. 1997 — NAVARRA, ESPAÑA',
                style: CravTextStyles.display.copyWith(
                  fontSize: 14,
                  color: CravColors.crav.withValues(alpha: 0.7),
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Delivery 25–35 min · Recogida en tienda',
                style: CravTextStyles.body.copyWith(
                  fontSize: 15,
                  color: CravColors.ink.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerLink extends StatelessWidget {
  const _DrawerLink({
    required this.index,
    required this.section,
    required this.onTap,
  });

  final int index;
  final CravSection section;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: section.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: CravColors.crav.withValues(alpha: 0.14),
              ),
            ),
          ),
          child: Row(
            children: [
              Text(
                index.toString().padLeft(2, '0'),
                style: CravTextStyles.body.copyWith(
                  fontSize: 12,
                  color: CravColors.red,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(width: 14),
              Text(
                section.label.toUpperCase(),
                style: CravTextStyles.display.copyWith(
                  fontSize: 24,
                  height: 1,
                  color: CravColors.ink,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              const Icon(Icons.arrow_outward, size: 18, color: CravColors.crav),
            ],
          ),
        ),
      ),
    );
  }
}

class _CravLogo extends StatelessWidget {
  const _CravLogo({required this.onTap, required this.fontSize});

  final VoidCallback onTap;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'CRAV CHICKEN, ir al inicio',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.rotate(
              angle: -0.14,
              child: Container(
                width: fontSize * 1.6,
                height: fontSize * 1.6,
                decoration: BoxDecoration(
                  color: CravColors.mustard,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: CravColors.crav, width: 2.2),
                ),
                child: Icon(
                  Icons.shopping_bag_outlined,
                  color: CravColors.crav,
                  size: fontSize * 0.95,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Crav',
                  style: CravTextStyles.display.copyWith(
                    fontSize: fontSize,
                    height: 0.76,
                    color: CravColors.ink,
                  ),
                ),
                Text(
                  'Chicken',
                  style: CravTextStyles.display.copyWith(
                    fontSize: fontSize,
                    height: 0.76,
                    color: CravColors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
