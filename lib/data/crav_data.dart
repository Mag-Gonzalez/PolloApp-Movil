import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';

/// Anclas de navegación de la one-page.
enum CravSection { hero, menu, spices, takeaway, layers, contact }

extension CravSectionLabel on CravSection {
  String get label => switch (this) {
    CravSection.hero => 'Inicio',
    CravSection.menu => 'Pollo',
    CravSection.spices => 'Especias',
    CravSection.takeaway => 'Take away',
    CravSection.layers => 'Despiece',
    CravSection.contact => 'Contacto',
  };
}

class MenuHighlight {
  const MenuHighlight({
    required this.title,
    required this.detail,
    required this.icon,
    required this.image,
    required this.background,
    required this.foreground,
    this.tilt = 0,
  });

  final String title;
  final String detail;
  final IconData icon;
  final String image;
  final Color background;
  final Color foreground;
  final double tilt;
}

const menuHighlights = [
  MenuHighlight(
    title: 'Alitas',
    detail: '6 uds · salsa de la casa',
    icon: Icons.kebab_dining,
    image: 'assets/images/menu_wings.jpg',
    background: CravColors.mustard,
    foreground: CravColors.crav,
    tilt: -0.07,
  ),
  MenuHighlight(
    title: 'Sándwich',
    detail: 'pechuga crunch · pan brioche',
    icon: Icons.lunch_dining,
    image: 'assets/images/menu_sandwich.jpg',
    background: CravColors.red,
    foreground: CravColors.beige,
    tilt: 0.05,
  ),
  MenuHighlight(
    title: 'Combos',
    detail: 'para compartir · crunch 24h',
    icon: Icons.rice_bowl,
    image: 'assets/images/menu_combo.jpg',
    background: CravColors.crav,
    foreground: CravColors.mustard,
    tilt: 0.09,
  ),
];

class ExperienceStat {
  const ExperienceStat(this.value, this.label);

  final String value;
  final String label;
}

const experienceStats = [
  ExperienceStat('450', 'kcal'),
  ExperienceStat('100%', 'pechuga real'),
  ExperienceStat('24h', 'crunch'),
];

class QualityFeature {
  const QualityFeature({
    required this.index,
    required this.value,
    required this.title,
    required this.description,
    required this.icon,
  });

  final String index;
  final String value;
  final String title;
  final String description;
  final IconData icon;
}

const qualityFeatures = [
  QualityFeature(
    index: '01',
    value: '12h',
    title: 'Marinado 12h',
    description: 'Cada pechuga descansa doce horas en nuestra marinada. El sabor llega al centro antes de tocar el aceite.',
    icon: Icons.timer_outlined,
  ),
  QualityFeature(
    index: '02',
    value: '11',
    title: '11 Especias',
    description: 'Once especias tostadas al momento construyen una corteza dorada con calor, ahumado y un final dulce.',
    icon: Icons.auto_awesome,
  ),
  QualityFeature(
    index: '03',
    value: '100%',
    title: 'Aceite 100% Vegetal',
    description: 'Fritura limpia en aceite vegetal fresco. Crujiente por fuera, jugoso por dentro, sin sabores pesados.',
    icon: Icons.eco_outlined,
  ),
];

class IngredientInfo {
  const IngredientInfo(this.label, this.icon);

  final String label;
  final IconData icon;
}

const ingredients = [
  IngredientInfo('Chile', Icons.local_fire_department),
  IngredientInfo('Trigo', Icons.grain),
  IngredientInfo('Cítrico', Icons.local_drink_outlined),
  IngredientInfo('Pollo', Icons.set_meal),
];

class DeliveryStop {
  const DeliveryStop({
    required this.code,
    required this.city,
    required this.eta,
    required this.image,
    required this.background,
    required this.foreground,
  });

  final String code;
  final String city;
  final String eta;
  final String image;
  final Color background;
  final Color foreground;
}

const deliveryStops = [
  DeliveryStop(
    code: 'ES / 01',
    image: 'assets/images/menu_combo.jpg',
    city: 'Pamplona',
    eta: 'Entrega 25 min',
    background: CravColors.red,
    foreground: CravColors.beige,
  ),
  DeliveryStop(
    code: 'ES / 02',
    image: 'assets/images/menu_sandwich.jpg',
    city: 'Madrid',
    eta: 'Entrega 30 min',
    background: CravColors.crav,
    foreground: CravColors.mustard,
  ),
  DeliveryStop(
    code: 'ES / 03',
    image: 'assets/images/menu_tenders.jpg',
    city: 'Barcelona',
    eta: 'Entrega 35 min',
    background: CravColors.beige,
    foreground: CravColors.crav,
  ),
  DeliveryStop(
    code: 'ES / 04',
    image: 'assets/images/menu_wings.jpg',
    city: 'Bilbao',
    eta: 'Entrega 35 min',
    background: CravColors.mustard,
    foreground: CravColors.crav,
  ),
];

const deliveryBadges = [
  'Pollo halal',
  'Aceite fresco',
  'Pack térmico',
  'Salsa aparte',
];

class SandwichLayerInfo {
  const SandwichLayerInfo({
    required this.index,
    required this.name,
    required this.detail,
    required this.color,
  });

  final String index;
  final String name;
  final String detail;
  final Color color;
}

const sandwichLayers = [
  SandwichLayerInfo(
    index: '01',
    name: 'Base brioche',
    detail: 'Sellada con mantequilla para aguantar todo el jugo.',
    color: CravColors.bun,
  ),
  SandwichLayerInfo(
    index: '02',
    name: 'Pepinillo crujiente',
    detail: 'Acidez fresca que corta la grasa y despierta el paladar.',
    color: Color(0xFF77C41E),
  ),
  SandwichLayerInfo(
    index: '03',
    name: 'Pechuga crunch',
    detail: 'Marinada 12 horas, rebozada a mano y frita al momento.',
    color: CravColors.chicken,
  ),
  SandwichLayerInfo(
    index: '04',
    name: 'Salsa CRAV',
    detail: 'Miel de chile, mostaza tostada y un toque secreto.',
    color: CravColors.red,
  ),
  SandwichLayerInfo(
    index: '05',
    name: 'Tapa brioche',
    detail: 'Sésamo dorado y mantequilla para cerrar la historia.',
    color: CravColors.mustard,
  ),
];

class OrderProduct {
  const OrderProduct({
    required this.id,
    required this.name,
    required this.detail,
    required this.price,
    required this.tag,
    required this.image,
    required this.background,
    required this.foreground,
  });

  final String id;
  final String name;
  final String detail;
  final int price;
  final String tag;
  final String image;
  final Color background;
  final Color foreground;
}

const orderProducts = [
  OrderProduct(
    id: 'sandwich',
    name: 'Sándwich CRAV Brioche',
    detail: 'Pechuga crunch 12h, pepinillo crujiente, salsa miel-chile y pan brioche.',
    price: 28900,
    tag: 'Clásico',
    image: 'assets/images/menu_sandwich.jpg',
    background: CravColors.red,
    foreground: CravColors.beige,
  ),
  OrderProduct(
    id: 'alitas',
    name: 'Alitas Crunch (6 uds)',
    detail:
        'Corteza de 11 especias frita al momento con salsa de la casa aparte.',
    price: 24900,
    tag: 'Top Ventas',
    image: 'assets/images/menu_wings.jpg',
    background: CravColors.mustard,
    foreground: CravColors.crav,
  ),
  OrderProduct(
    id: 'combo',
    name: 'Combo Crunch Club',
    detail: 'Sándwich CRAV + 4 alitas crunch + patatas rústicas + bebida fría.',
    price: 42900,
    tag: 'Para Compartir',
    image: 'assets/images/menu_combo.jpg',
    background: CravColors.crav,
    foreground: CravColors.mustard,
  ),
  OrderProduct(
    id: 'tenders',
    name: 'Tenders 11 Especias (5 uds)',
    detail:
        'Tiras de pechuga 100% real con doble empanado dorado y dip a elegir.',
    price: 26900,
    tag: 'Sin Hueso',
    image: 'assets/images/menu_tenders.jpg',
    background: CravColors.beige,
    foreground: CravColors.crav,
  ),
];

const sauces = ['Miel de Chile', 'Mostaza Tostada', 'BBQ Ahumada', 'Sin salsa'];

/// Formato de precio con separador de miles: `$28.900 COP`.
String formatCop(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buffer.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) buffer.write('.');
  }
  return '\$${buffer.toString()} COP';
}
