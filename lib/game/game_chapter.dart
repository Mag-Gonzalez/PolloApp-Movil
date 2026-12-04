import 'dart:ui';

import 'adventure.dart';
import 'endless_course.dart';
import 'kitchen_course.dart';

/// Un capítulo jugable de la aventura finita.
///
/// El motor es el mismo para todos los capítulos: cambian los tramos, la
/// apertura, el jefe y la ambientación. El capítulo del Valle conserva
/// exactamente la geometría y los tiempos aprobados.
enum GameChapter {
  valley(
    numeral: 'CAPÍTULO I',
    title: 'VALLE DE HAMBURGUESAS',
    world: AdventureWorld.valley,
    openingWidth: 512,
    openingCheckpoint: 430,
    bossIndex: SegmentPlan.levelOneBossIndex,
    arena: SegmentPlan.valleyArena,
    exit: SegmentPlan.chapterExitValley,
    fragmentNumber: 1,
    fragmentLabel: 'Fragmento I · Valle de hamburguesas',
    hudLabel: 'Valle de hamburguesas',
    continuation: 'El rastro de savia oscura se hunde en el Jardín carnívoro.',
    backdropLight: Color(0xffffffff),
  ),
  forest(
    numeral: 'CAPÍTULO II',
    title: 'JARDÍN CARNÍVORO',
    world: AdventureWorld.forest,
    openingWidth: 448,
    openingCheckpoint: 436,
    bossIndex: SegmentPlan.forestBossIndex,
    arena: SegmentPlan.forestArena,
    exit: SegmentPlan.chapterExitForest,
    fragmentNumber: 2,
    fragmentLabel: 'Fragmento II · Jardín carnívoro',
    hudLabel: 'Jardín carnívoro',
    continuation: 'Con el segundo fragmento recuperado, el pollo descubrió el camino hacia la cocina prohibida. Allí lo esperaba el responsable de todo: el Chef del Caos.',
    backdropLight: Color(0xff8fae7e),
  ),
  kitchen(
    numeral: 'CAPÍTULO III',
    title: 'COCINA PROHIBIDA',
    world: AdventureWorld.factory,
    openingWidth: 384,
    openingCheckpoint: 350,
    bossIndex: KitchenCourse.bossIndex,
    arena: KitchenCourse.arena,
    exit: KitchenCourse.exit,
    fragmentNumber: 3,
    fragmentLabel: 'Fragmento III · Cocina prohibida',
    hudLabel: 'Cocina prohibida',
    continuation: 'La Gran Receta est? restaurada.',
    backdropLight: Color(0xffffb079),
  );

  const GameChapter({
    required this.numeral,
    required this.title,
    required this.world,
    required this.openingWidth,
    required this.openingCheckpoint,
    required this.bossIndex,
    required this.arena,
    required this.exit,
    required this.fragmentNumber,
    required this.fragmentLabel,
    required this.hudLabel,
    required this.continuation,
    required this.backdropLight,
  });

  final String numeral;
  final String title;
  final AdventureWorld world;
  final double openingWidth;
  final double openingCheckpoint;
  final int bossIndex;
  final SegmentPlan arena;
  final SegmentPlan exit;
  final int fragmentNumber;
  final String fragmentLabel;
  final String hudLabel;
  final String continuation;
  final Color backdropLight;

  bool get isValley => this == GameChapter.valley;
  bool get isForest => this == GameChapter.forest;

  bool get isKitchen => this == GameChapter.kitchen;

  String get fragmentRoman => switch (fragmentNumber) {
    1 => 'I',
    2 => 'II',
    _ => 'III',
  };

  int get exitIndex => bossIndex + 1;

  double get chapterEnd => openingWidth + (exitIndex + 1) * SegmentPlan.width;

  double get finishX => chapterEnd - 78;

  List<SegmentPlan> get segments => switch (this) {
    GameChapter.valley => SegmentPlan.levelOne,
    GameChapter.forest => SegmentPlan.forest,
    GameChapter.kitchen => KitchenCourse.segments,
  };
}
