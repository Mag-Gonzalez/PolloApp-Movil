import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/crav_data.dart';
import '../theme/crav_theme.dart';
import '../widgets/crav_buttons.dart';
import '../widgets/crav_text.dart';
import '../widgets/responsive.dart';

class SiteFooter extends StatelessWidget {
  const SiteFooter({
    super.key,
    required this.onNavigate,
    required this.onOrder,
  });

  final ValueChanged<CravSection> onNavigate;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;

    return Container(
      color: CravColors.beige,
      child: Column(
        children: [
          const _MarqueeBanner(),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.pagePadding,
              vertical: compact ? 28 : 36,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1600),
                child: Column(
                  children: [
                    _FooterNav(compact: compact, onNavigate: onNavigate),
                    const SizedBox(height: 22),
                    Divider(color: CravColors.crav.withValues(alpha: 0.16)),
                    SizedBox(height: compact ? 26 : 32),
                    _FooterColumns(compact: compact, onOrder: onOrder),
                    SizedBox(height: compact ? 28 : 34),
                    Divider(color: CravColors.crav.withValues(alpha: 0.16)),
                    SizedBox(height: compact ? 18 : 20),
                    _LegalRow(compact: compact, onNavigate: onNavigate),
                    SizedBox(height: compact ? 18 : 22),
                    _GiantFooterMark(compact: compact),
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

class _MarqueeBanner extends StatefulWidget {
  const _MarqueeBanner();

  @override
  State<_MarqueeBanner> createState() => _MarqueeBannerState();
}

class _MarqueeBannerState extends State<_MarqueeBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  );

  @override
  void initState() {
    super.initState();
    _controller.repeat();
  }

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
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final style = CravTextStyles.chunky.copyWith(
      fontSize: compact ? 22 : 30,
      color: CravColors.beige,
      height: 1,
      letterSpacing: 0.5,
    );
    const unit = 'Crispy fresh  ✦  Bold flavor  ✦  ';

    return Container(
      decoration: const BoxDecoration(
        color: CravColors.red,
        border: Border(
          top: BorderSide(color: CravColors.crav, width: 2.4),
          bottom: BorderSide(color: CravColors.crav, width: 2.4),
        ),
      ),
      padding: EdgeInsets.symmetric(vertical: compact ? 8 : 10),
      child: ClipRect(
        child: ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final painter = TextPainter(
                text: TextSpan(text: unit, style: style),
                textDirection: TextDirection.ltr,
                maxLines: 1,
              )..layout();
              final unitWidth = painter.width;

              return SizedBox(
                height: painter.height,
                width: constraints.maxWidth,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final offset = -_controller.value * unitWidth;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: offset,
                          top: 0,
                          child: Text(
                            unit * 6,
                            style: style,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FooterNav extends StatelessWidget {
  const _FooterNav({required this.compact, required this.onNavigate});

  final bool compact;
  final ValueChanged<CravSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: compact ? 18 : 28,
          runSpacing: 4,
          children: [
            for (final section in CravSection.values)
              CravNavLink(
                label: section.label,
                fontSize: compact ? 15.5 : 16,
                onTap: () => onNavigate(section),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'EST. 1997 — NAVARRA, ESPAÑA',
          style: CravTextStyles.display.copyWith(
            fontSize: compact ? 13 : 14,
            color: CravColors.crav.withValues(alpha: 0.7),
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

class _FooterColumns extends StatelessWidget {
  const _FooterColumns({required this.compact, required this.onOrder});

  final bool compact;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final brand = Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          'CRAV',
          style: CravTextStyles.display.copyWith(
            fontSize: compact ? 42 : 48,
            height: 0.78,
            color: CravColors.ink,
          ),
        ),
        Text(
          'CHICKEN',
          style: CravTextStyles.display.copyWith(
            fontSize: compact ? 42 : 48,
            height: 0.78,
            color: CravColors.red,
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            'Pollo frito de pechuga real, marinado 12 horas y rebozado a mano. Hecho para los que no se conforman con un crunch cualquiera.',
            textAlign: compact ? TextAlign.center : TextAlign.left,
            style: CravTextStyles.body.copyWith(
              fontSize: compact ? 15 : 15.5,
              height: 1.2,
              color: CravColors.ink.withValues(alpha: 0.68),
            ),
          ),
        ),
        const SizedBox(height: 16),
        CravButton(
          label: 'Ordenar ahora',
          icon: Icons.shopping_bag_outlined,
          fontSize: 17,
          onPressed: onOrder,
        ),
      ],
    );

    final contacts = [
      _ContactGroup(
        title: 'Visítanos',
        icon: Icons.place_outlined,
        lines: const ['Calle Mayor 12', '31001 Pamplona, Navarra'],
      ),
      _ContactGroup(
        title: 'Escríbenos',
        icon: Icons.mail_outline,
        lines: const ['hola@cravchicken.es', '+34 948 00 19 97'],
      ),
      _ContactGroup(
        title: 'Horario',
        icon: Icons.schedule,
        lines: const [
          'L–J 12:00 – 23:00',
          'V–S 12:00 – 01:00 · D 12:00 – 22:30',
        ],
      ),
    ];

    if (compact) {
      return Column(
        children: [
          brand,
          const SizedBox(height: 28),
          for (final group in contacts) ...[group, const SizedBox(height: 20)],
          const _SocialGroup(),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 11, child: brand),
        const SizedBox(width: 24),
        for (final group in contacts) ...[
          Expanded(flex: 9, child: group),
          const SizedBox(width: 16),
        ],
        const Expanded(flex: 8, child: _SocialGroup()),
      ],
    );
  }
}

class _ContactGroup extends StatelessWidget {
  const _ContactGroup({
    required this.title,
    required this.icon,
    required this.lines,
  });

  final String title;
  final IconData icon;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: CravColors.red),
            const SizedBox(width: 6),
            Text(
              title.toUpperCase(),
              style: CravTextStyles.label.copyWith(
                fontSize: compact ? 13 : 14,
                color: CravColors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              line,
              textAlign: compact ? TextAlign.center : TextAlign.left,
              style: CravTextStyles.body.copyWith(
                fontSize: compact ? 14.5 : 15,
                height: 1.15,
                color: CravColors.ink.withValues(alpha: 0.76),
              ),
            ),
          ),
      ],
    );
  }
}

class _SocialGroup extends StatelessWidget {
  const _SocialGroup();

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final links = [
      _SocialLink('TikTok', Icons.music_note, 'https://www.tiktok.com'),
      _SocialLink(
        'Instagram',
        Icons.arrow_outward,
        'https://www.instagram.com',
      ),
      _SocialLink('YouTube', Icons.arrow_outward, 'https://www.youtube.com'),
    ];

    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.alternate_email, size: 16, color: CravColors.red),
            const SizedBox(width: 6),
            Text(
              'SÍGUENOS',
              style: CravTextStyles.label.copyWith(
                fontSize: compact ? 13 : 14,
                color: CravColors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          alignment: compact ? WrapAlignment.center : WrapAlignment.start,
          children: [
            for (final link in links)
              _SocialLinkTile(link: link, compact: compact),
          ],
        ),
      ],
    );
  }
}

class _SocialLink {
  const _SocialLink(this.label, this.icon, this.url);

  final String label;
  final IconData icon;
  final String url;
}

class _SocialLinkTile extends StatefulWidget {
  const _SocialLinkTile({required this.link, required this.compact});

  final _SocialLink link;
  final bool compact;

  @override
  State<_SocialLinkTile> createState() => _SocialLinkTileState();
}

class _SocialLinkTileState extends State<_SocialLinkTile> {
  bool _hovered = false;

  Future<void> _open() async {
    final uri = Uri.parse(widget.link.url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _open,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.link.icon,
              size: 15,
              color: _hovered ? CravColors.red : CravColors.crav,
            ),
            const SizedBox(width: 5),
            Text(
              widget.link.label.toUpperCase(),
              style: CravTextStyles.display.copyWith(
                fontSize: widget.compact ? 14.5 : 15,
                color: _hovered ? CravColors.red : CravColors.ink,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalRow extends StatelessWidget {
  const _LegalRow({required this.compact, required this.onNavigate});

  final bool compact;
  final ValueChanged<CravSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    final copyright = Text(
      '© 2026 CRAV CHICKEN — TODOS LOS DERECHOS RESERVADOS.',
      textAlign: TextAlign.center,
      style: CravTextStyles.display.copyWith(
        fontSize: compact ? 10.5 : 11,
        color: CravColors.ink.withValues(alpha: 0.5),
        letterSpacing: 0.9,
      ),
    );
    final tagline = Text(
      'PECHUGA REAL · 11 ESPECIAS · CRUNCH 24H',
      textAlign: TextAlign.center,
      style: CravTextStyles.label.copyWith(
        fontSize: compact ? 10.5 : 11,
        color: CravColors.ink.withValues(alpha: 0.55),
      ),
    );

    final links = Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 6,
      children: [
        _LegalLink(label: 'Privacidad', onTap: () => _showPending(context)),
        _LegalLink(label: 'Cookies', onTap: () => _showPending(context)),
        _LegalLink(
          label: 'Arriba',
          icon: Icons.arrow_outward,
          onTap: () => onNavigate(CravSection.hero),
        ),
      ],
    );

    if (compact) {
      return Column(
        children: [
          copyright,
          const SizedBox(height: 6),
          tagline,
          const SizedBox(height: 10),
          links,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: copyright),
        Expanded(child: tagline),
        links,
      ],
    );
  }

  void _showPending(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Documento próximamente disponible.'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.label, required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label.toUpperCase(),
              style: CravTextStyles.display.copyWith(
                fontSize: 12,
                color: CravColors.red,
                letterSpacing: 0.4,
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 3),
              Icon(icon, size: 13, color: CravColors.red),
            ],
          ],
        ),
      ),
    );
  }
}

class _GiantFooterMark extends StatelessWidget {
  const _GiantFooterMark({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: StrokedText(
              'Crav',
              style: CravTextStyles.chunky.copyWith(
                fontSize: 430,
                height: 0.72,
                color: CravColors.red,
              ),
              strokeColor: CravColors.beige,
              strokeWidth: 16,
              fillColor: CravColors.red,
            ),
          ),
          Positioned(
            top: 0,
            right: compact ? 4 : 10,
            child: Transform.rotate(
              angle: 0.03,
              child: Text(
                'CHICKEN',
                style: CravTextStyles.display.copyWith(
                  fontSize: compact ? 14 : 18,
                  color: CravColors.crav,
                  letterSpacing: compact ? 2 : 4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
