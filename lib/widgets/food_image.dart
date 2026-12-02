import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';

/// Foto de comida de las cards de menú/pedido.
///
/// Siempre ocupa el espacio que le da el padre y recorta con `BoxFit.cover`
/// para que las proporciones queden limpias en móvil y escritorio. Si el
/// asset faltara, muestra un marcador en vez de romper el layout.
class FoodImage extends StatelessWidget {
  const FoodImage({
    super.key,
    required this.asset,
    this.radius = 14,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.semanticLabel,
  });

  final String asset;
  final double radius;
  final BoxFit fit;
  final Alignment alignment;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        asset,
        fit: fit,
        alignment: alignment,
        width: double.infinity,
        height: double.infinity,
        semanticLabel: semanticLabel,
        errorBuilder: (context, error, stackTrace) {
          return ColoredBox(
            color: CravColors.crav.withValues(alpha: 0.1),
            child: Center(
              child: Icon(
                Icons.restaurant,
                color: CravColors.crav.withValues(alpha: 0.45),
                size: 32,
              ),
            ),
          );
        },
      ),
    );
  }
}
