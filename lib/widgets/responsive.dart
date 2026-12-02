import 'package:material_ui/material_ui.dart';

/// Puntos de quiebre compartidos por toda la app.
///
/// La prioridad es móvil: por debajo de 700 px todo se apila o se convierte
/// en carrusel horizontal, entre 700 y 1100 px se usa una rejilla intermedia
/// y a partir de 1100 px se recupera el layout ancho de la web.
abstract final class CravBreakpoints {
  static const compact = 700.0;
  static const wide = 1100.0;
}

extension CravLayout on BuildContext {
  Size get viewportSize => MediaQuery.sizeOf(this);

  double get screenWidth => MediaQuery.sizeOf(this).width;

  bool get isCompact => screenWidth < CravBreakpoints.compact;

  bool get isMedium =>
      screenWidth >= CravBreakpoints.compact &&
      screenWidth < CravBreakpoints.wide;

  bool get isWide => screenWidth >= CravBreakpoints.wide;

  bool get reduceMotion => MediaQuery.maybeOf(this)?.disableAnimations ?? false;

  double get pagePadding {
    if (isCompact) return 20;
    if (isWide) return 40;
    return 28;
  }

  double get sectionSpacing {
    if (isCompact) return 72;
    if (isWide) return 96;
    return 84;
  }

  /// Escala tipográfica fluida acotada, equivalente a los `clamp()` del CSS.
  double fluid(double min, double preferredVw, double max) {
    final value = screenWidth * preferredVw / 100;
    return value.clamp(min, max);
  }

  EdgeInsets get horizontalPagePadding =>
      EdgeInsets.symmetric(horizontal: pagePadding);
}
