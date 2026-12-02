import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';
import 'crav_text.dart';
import 'responsive.dart';

/// Botón principal con borde y sombra dura, como los CTA de la web.
class CravButton extends StatefulWidget {
  const CravButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.fontSize = 20,
    this.expand = false,
    this.enabled = true,
    this.background = CravColors.red,
    this.foreground = Colors.white,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final double fontSize;
  final bool expand;
  final bool enabled;
  final Color background;
  final Color foreground;

  @override
  State<CravButton> createState() => _CravButtonState();
}

class _CravButtonState extends State<CravButton> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !context.reduceMotion;
    final pressed = active && _pressed;
    final lifted = active && _hovered && !_pressed;

    final button = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(
        0,
        pressed ? 3 : (lifted ? -3 : 0),
        0,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: widget.icon == null ? 26 : 22,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: widget.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: _focused ? CravColors.mustard : CravColors.crav,
          width: _focused ? 3.5 : 2.6,
        ),
        boxShadow: pressed
            ? hardShadow(
                color: CravColors.crav.withValues(alpha: 0.35),
                dx: 2,
                dy: 2,
              )
            : hardShadow(dx: 5, dy: 5),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(
                widget.icon,
                size: widget.fontSize + 2,
                color: widget.foreground,
              ),
              const SizedBox(width: 8),
            ],
            Text(
              widget.label.toUpperCase(),
              style: CravTextStyles.display.copyWith(
                fontSize: widget.fontSize,
                height: 1,
                color: widget.foreground,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: widget.enabled,
        onShowFocusHighlight: (value) {
          if (_focused != value) setState(() => _focused = value);
        },
        mouseCursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed();
              return null;
            },
          ),
        },
        child: MouseRegion(
          cursor: widget.enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) {
            setState(() {
              _hovered = false;
              _pressed = false;
            });
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: widget.enabled
                ? (_) => setState(() => _pressed = true)
                : null,
            onTapCancel: widget.enabled
                ? () => setState(() => _pressed = false)
                : null,
            onTapUp: widget.enabled
                ? (_) => setState(() => _pressed = false)
                : null,
            onTap: widget.enabled ? widget.onPressed : null,
            child: SizedBox(
              width: widget.expand ? double.infinity : null,
              child: widget.enabled
                  ? button
                  : Opacity(opacity: 0.45, child: button),
            ),
          ),
        ),
      ),
    );
  }
}

/// Enlace de navegación con subrayado animado al hover/foco.
class CravNavLink extends StatefulWidget {
  const CravNavLink({
    super.key,
    required this.label,
    required this.onTap,
    this.fontSize = 16,
    this.color = CravColors.ink,
  });

  final String label;
  final VoidCallback onTap;
  final double fontSize;
  final Color color;

  @override
  State<CravNavLink> createState() => _CravNavLinkState();
}

class _CravNavLinkState extends State<CravNavLink> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final highlighted = _hovered || _focused;
    return Semantics(
      button: true,
      label: widget.label,
      child: FocusableActionDetector(
        onShowFocusHighlight: (value) {
          if (_focused != value) setState(() => _focused = value);
        },
        mouseCursor: SystemMouseCursors.click,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.label.toUpperCase(),
                    style: CravTextStyles.display.copyWith(
                      fontSize: widget.fontSize,
                      height: 1,
                      color: highlighted ? CravColors.red : widget.color,
                      letterSpacing: 0.4,
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 2.4,
                    width: highlighted ? 24 : 0,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(
                      color: CravColors.red,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
