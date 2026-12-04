import 'dart:ui';

import 'adventure.dart';
import 'endless_course.dart';

abstract final class KitchenCourse {
  static const _floor = SegmentPlan.floor;
  static const _full = SegmentPlan.full;
  static const bossIndex = 18;

  static const segments = <SegmentPlan>[
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, _floor, 132, 33), Rect.fromLTWH(184, _floor, 200, 33)],
      ledges: [Rect.fromLTWH(207, 156, 58, 10)],
      risingTraps: [RisingTrapPlan(290, phase: .4)],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(132, 199, 52, 17))],
      sectionTitle: 'LOS HORNOS INFERNALES',
      routeLabel: 'Espera a que se apague la llama',
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [Rect.fromLTWH(0, _floor, 85, 33), Rect.fromLTWH(297, _floor, 87, 33)],
      ledges: [
        Rect.fromLTWH(104, 159, 49, 11),
        Rect.fromLTWH(169, 142, 61, 12),
        Rect.fromLTWH(246, 159, 48, 11),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(85, 199, 212, 17))],
      pickups: [CoursePickupPlan(Rect.fromLTWH(195, 105, 14, 14))],
    ),
    SegmentPlan(
      SegmentKind.patrol,
      [_full],
      ledges: [Rect.fromLTWH(209, 126, 78, 12)],
      enemies: [(left: 93, right: 149, floor: _floor, pickle: false)],
      shooters: [CourseShooterPlan(264, 126, enemy: FoodEnemy.pepper)],
      boxes: [(x: 48, y: 109, floor: _floor, power: -1)],
    ),
    SegmentPlan(
      SegmentKind.gap,
      [
        Rect.fromLTWH(0, _floor, 99, 33),
        Rect.fromLTWH(154, _floor, 88, 33),
        Rect.fromLTWH(299, _floor, 85, 33),
      ],
      risingTraps: [RisingTrapPlan(181, height: 32, phase: 1.2)],
      hazardVolumes: [
        HazardVolumePlan(Rect.fromLTWH(99, 199, 55, 17)),
        HazardVolumePlan(Rect.fromLTWH(242, 199, 57, 17)),
      ],
    ),
    SegmentPlan(
      SegmentKind.steps,
      [_full],
      ledges: [
        Rect.fromLTWH(101, 156, 63, 10),
        Rect.fromLTWH(181, 131, 72, 10),
        Rect.fromLTWH(268, 154, 47, 10),
      ],
      enemies: [(left: 322, right: 362, floor: _floor, pickle: true)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(213, 98, 14, 14), heart: true)],
      risingTraps: [RisingTrapPlan(52, phase: 1.8)],
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, _floor, 114, 33), Rect.fromLTWH(279, _floor, 105, 33)],
      ledges: [
        Rect.fromLTWH(133, 155, 65, 11),
        Rect.fromLTWH(217, 162, 55, 11),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(114, 199, 165, 17))],
      flyer: (left: 309, right: 354, floor: 61, pickle: false),
    ),
    SegmentPlan(
      SegmentKind.gauntlet,
      [_full],
      risingTraps: [
        RisingTrapPlan(94, overhead: true, width: 30, period: 3.4),
        RisingTrapPlan(219, overhead: true, width: 32, period: 3.8, phase: 1.5),
      ],
      sectionTitle: 'LA MÁQUINA DEL BANQUETE',
      routeLabel: 'Cruza cuando suban las prensas',
    ),
    SegmentPlan(
      SegmentKind.loose,
      [Rect.fromLTWH(0, _floor, 83, 33), Rect.fromLTWH(304, _floor, 80, 33)],
      movingPlatforms: [
        MovingPlatformPlan(Rect.fromLTWH(89, 158, 61, 9), Offset(0, -20)),
        MovingPlatformPlan(Rect.fromLTWH(224, 157, 65, 9), Offset(12, 0)),
      ],
      loose: Rect.fromLTWH(158, 153, 60, 9),
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(83, 199, 221, 17))],
    ),
    SegmentPlan(
      SegmentKind.steps,
      [_full],
      ledges: [Rect.fromLTWH(87, 155, 57, 11), Rect.fromLTWH(191, 148, 51, 11)],
      puzzleKind: PuzzleKind.switchDoor,
      switchPad: Rect.fromLTWH(149, 46, 20, 18),
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, _floor, 92, 33), Rect.fromLTWH(309, _floor, 75, 33)],
      ledges: [
        Rect.fromLTWH(110, 157, 55, 11),
        Rect.fromLTWH(253, 158, 49, 11),
      ],
      movingPlatforms: [
        MovingPlatformPlan(Rect.fromLTWH(181, 149, 54, 9), Offset(0, -24)),
      ],
      risingTraps: [RisingTrapPlan(235, width: 16, height: 46, phase: 1)],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(92, 199, 217, 17))],
    ),
    SegmentPlan(
      SegmentKind.patrol,
      [_full],
      risingTraps: [RisingTrapPlan(177, overhead: true, width: 36, phase: .7)],
      ledges: [Rect.fromLTWH(245, 127, 79, 11)],
      shooters: [CourseShooterPlan(300, 127, enemy: FoodEnemy.onion)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(260, 94, 14, 14), heart: true)],
    ),
    SegmentPlan(
      SegmentKind.loose,
      [Rect.fromLTWH(0, _floor, 121, 33), Rect.fromLTWH(275, _floor, 109, 33)],
      loose: Rect.fromLTWH(143, 158, 49, 9),
      ledges: [Rect.fromLTWH(211, 152, 54, 11)],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(121, 199, 154, 17))],
    ),
    SegmentPlan(
      SegmentKind.gauntlet,
      [_full],
      risingTraps: [
        RisingTrapPlan(85, height: 33, phase: .4),
        RisingTrapPlan(181, overhead: true, width: 28, phase: 1.8),
        RisingTrapPlan(285, height: 33, phase: 2.2),
      ],
      pickups: [CoursePickupPlan(Rect.fromLTWH(238, 163, 14, 14))],
    ),
    SegmentPlan(
      SegmentKind.pantry,
      [_full],
      tunnelRoofs: [Rect.fromLTWH(60, 106, 174, 42)],
      cages: [91, 154, 217],
      cannons: [CourseCannonPlan(x: 273, laneY: 153, range: 245)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(172, 164, 14, 14))],
      sectionTitle: 'CORREDOR DE LOS PRISIONEROS',
      routeLabel: 'Agáchate bajo los conductos',
    ),
    SegmentPlan(
      SegmentKind.pantry,
      [_full],
      tunnelRoofs: [
        Rect.fromLTWH(30, 107, 102, 42),
        Rect.fromLTWH(192, 107, 106, 42),
      ],
      cages: [75, 239],
      cannons: [CourseCannonPlan(x: 324, laneY: 154, range: 280, phase: 1.3)],
    ),
    SegmentPlan(
      SegmentKind.pantry,
      [_full],
      tunnelRoofs: [Rect.fromLTWH(115, 108, 141, 42)],
      cages: [147, 218],
      cannons: [CourseCannonPlan(x: 36, laneY: 153, direction: 1, range: 274)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(209, 163, 14, 14))],
    ),
    SegmentPlan(
      SegmentKind.pantry,
      [_full],
      tunnelRoofs: [Rect.fromLTWH(64, 108, 182, 42)],
      cages: [129, 202],
      cannons: [CourseCannonPlan(x: 280, laneY: 153, range: 244, phase: .8)],
    ),
    SegmentPlan(
      SegmentKind.rest,
      [_full],
      pickups: [CoursePickupPlan(Rect.fromLTWH(275, 159, 14, 14), heart: true)],
      sectionTitle: 'ANTESALA DEL CHEF',
    ),
  ];

  static const arena = SegmentPlan(
    SegmentKind.ridge,
    [_full],
    ledges: [
      Rect.fromLTWH(64, 154, 49, 9),
      ArenaBoss.chefLeftLedge,
      Rect.fromLTWH(166, 125, 39, 9),
      ArenaBoss.chefRightLedge,
      Rect.fromLTWH(307, 87, 32, 9),
    ],
    dynamicBossPlatforms: true,
    pickups: [CoursePickupPlan(Rect.fromLTWH(104, 112, 14, 14), heart: true)],
  );

  static const exit = SegmentPlan(
    SegmentKind.rest,
    [_full],
    cages: [91, 167, 236],
    sectionTitle: 'GRAN RECETA RESTAURADA',
    routeLabel: 'Pollos rescatados',
  );
}
