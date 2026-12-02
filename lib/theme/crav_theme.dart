import 'package:material_ui/material_ui.dart';

/// Paleta y tipografía tomadas directamente de la web de CRAV CHICKEN.
abstract final class CravColors {
  static const beige = Color(0xFFF5E3CD);
  static const cream = Color(0xFFFFF6E6);
  static const red = Color(0xFFF91814);
  static const mustard = Color(0xFFFFD750);
  static const mustardDark = Color(0xFFF4A804);
  static const crav = Color(0xFF4C0016);
  static const ink = Color(0xFF1B1B1B);
  static const leaf = Color(0xFF60A905);
  static const bun = Color(0xFFC46C2A);
  static const chicken = Color(0xFFFFB347);
}

abstract final class CravFonts {
  static const display = 'MouseMemoirs';
  static const chunky = 'Modak';
}

abstract final class CravTextStyles {
  static const display = TextStyle(
    fontFamily: CravFonts.display,
    fontWeight: FontWeight.w400,
    height: 0.84,
    letterSpacing: 0.2,
  );

  static const chunky = TextStyle(
    fontFamily: CravFonts.chunky,
    fontWeight: FontWeight.w400,
    height: 1,
    letterSpacing: 0.2,
  );

  static const body = TextStyle(
    fontFamily: CravFonts.display,
    fontWeight: FontWeight.w400,
    height: 1.18,
    letterSpacing: 0.15,
  );

  static const label = TextStyle(
    fontFamily: CravFonts.chunky,
    height: 1.05,
    letterSpacing: 0.4,
  );
}

ThemeData buildCravTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: CravColors.beige,
    fontFamily: CravFonts.display,
  );

  final scheme = base.colorScheme.copyWith(
    primary: CravColors.red,
    onPrimary: Colors.white,
    secondary: CravColors.mustard,
    onSecondary: CravColors.crav,
    surface: CravColors.beige,
    onSurface: CravColors.ink,
    error: CravColors.red,
    onError: Colors.white,
  );

  return base.copyWith(
    colorScheme: scheme,
    splashFactory: InkSparkle.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: CravColors.red,
      selectionColor: Color(0x55F91814),
      selectionHandleColor: CravColors.red,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CravColors.cream,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: CravTextStyles.body.copyWith(
        color: CravColors.ink.withValues(alpha: 0.4),
        fontSize: 14,
      ),
      labelStyle: CravTextStyles.body.copyWith(
        color: CravColors.crav.withValues(alpha: 0.75),
        fontSize: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: CravColors.crav.withValues(alpha: 0.28),
          width: 1.4,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: CravColors.crav.withValues(alpha: 0.28),
          width: 1.4,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: CravColors.red, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: CravColors.red, width: 1.6),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: CravColors.crav,
      contentTextStyle: TextStyle(
        fontFamily: CravFonts.display,
        color: CravColors.beige,
        fontSize: 15,
      ),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: DividerThemeData(
      color: CravColors.crav.withValues(alpha: 0.16),
      thickness: 1,
      space: 1,
    ),
  );
}
