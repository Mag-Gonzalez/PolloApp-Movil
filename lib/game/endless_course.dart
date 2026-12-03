import 'dart:math' as math;
import 'dart:ui';

import 'adventure.dart';

enum CourseTheme {
  golden('Valle dorado', Color(0xffffffff)),
  orange('Atardecer naranja', Color(0xffffc9a0)),
  violet('Crepúsculo violeta', Color(0xffc793ea)),
  night('Noche azul', Color(0xff586da6), stars: 1),
  spicy('Zona picante', Color(0xffed938b)),
  emerald('Amanecer esmeralda', Color(0xffa4e9c3));

  const CourseTheme(this.label, this.light, {this.stars = 0});

  final String label;
  final Color light;
  final double stars;
}

class CourseClimate {
  const CourseClimate(this.current, this.next, this.blend, this.progress);

  static const interval = 250;
  static const transition = 55;
  final CourseTheme current;
  final CourseTheme next;
  final double blend;
  final int progress;

  Color get light => Color.lerp(current.light, next.light, blend)!;
  double get stars => current.stars + (next.stars - current.stars) * blend;

  factory CourseClimate.at(double meters) {
    final index = (meters / interval).floor();
    final phase = meters % interval;
    final t = ((phase - interval + transition) / transition).clamp(0.0, 1.0);
    final themes = CourseTheme.values;
    return CourseClimate(
      themes[index % themes.length],
      themes[(index + 1) % themes.length],
      t * t * (3 - 2 * t),
      (phase * 100 / interval).floor(),
    );
  }
}

typedef CourseEnemy = ({double left, double right, double floor, bool pickle});
typedef CourseBox = ({double x, double y, double floor, int power});

class PlayerKinematics {
  static const width = 16.0;
  static const height = 42.0;
  static const crouchedHeight = 24.0;
  static const crouchedRunSpeed = 68.0;
  static const runSpeed = 123.0;
  static const groundAcceleration = 1100.0;
  static const airAcceleration = 660.0;
  static const groundFriction = 1050.0;
  static const airFriction = 300.0;
  static const jumpSpeed = 345.0;
  static const riseGravity = 850.0;
  static const fallGravity = 1120.0;
  static const terminalFallSpeed = 390.0;
  static const step = 1 / 120;

  static List<Rect> jumpTrajectory(
    Offset origin, {
    double horizontalSpeed = runSpeed,
  }) {
    final path = <Rect>[];
    var x = origin.dx;
    var y = origin.dy;
    var velocityX = 0.0;
    var velocityY = -jumpSpeed;
    var hasRisen = false;
    for (var i = 0; i < 180; i++) {
      velocityX = math.min(
        runSpeed,
        velocityX + (i == 0 ? groundAcceleration : airAcceleration) * step,
      );
      velocityY = math.min(
        terminalFallSpeed,
        velocityY + (velocityY < 0 ? riseGravity : fallGravity) * step,
      );
      y += velocityY * step;
      x += math.min(horizontalSpeed, velocityX) * step;
      path.add(Rect.fromLTWH(x, y, width, height));
      hasRisen |= y < origin.dy;
      if (hasRisen && y >= origin.dy) break;
    }
    return path;
  }

  static bool canJumpBetween(Rect from, Rect to, Iterable<Rect> surfaces) {
    final solids = surfaces.toList();
    for (final initialVelocity in [-jumpSpeed, 0.0]) {
      final holdDurations = initialVelocity == 0
          ? [180]
          : [8, 16, 24, 36, 48, 72, 120];
      for (final holdFrames in holdDurations) {
        for (
          var startX = from.left;
          startX <= from.right - width;
          startX += 4
        ) {
          var player = Rect.fromLTWH(startX, from.top - height, width, height);
          var velocityY = initialVelocity;
          var velocityX = 0.0;
          var grounded = true;
          var landed = false;
          for (var frame = 0; frame < 180; frame++) {
            final beforeX = player;
            if (frame < holdFrames) {
              velocityX = math.min(
                runSpeed,
                velocityX +
                    (grounded ? groundAcceleration : airAcceleration) * step,
              );
            } else {
              final friction = grounded ? groundFriction : airFriction;
              velocityX = velocityX > 0
                  ? math.max(0, velocityX - friction * step)
                  : math.min(0, velocityX + friction * step);
            }

            var nextX = player.left + velocityX * step;
            for (final solid in solids) {
              if (beforeX.bottom <= solid.top || beforeX.top >= solid.bottom) {
                continue;
              }
              if (beforeX.right <= solid.left && nextX + width > solid.left) {
                nextX = math.min(nextX, solid.left - width);
                velocityX = 0;
              }
            }

            final beforeY = Rect.fromLTWH(nextX, player.top, width, height);
            velocityY = math.min(
              terminalFallSpeed,
              velocityY + (velocityY < 0 ? riseGravity : fallGravity) * step,
            );
            var nextY = player.top + velocityY * step;
            Rect? contact;
            for (final solid in solids) {
              if (beforeY.right <= solid.left || beforeY.left >= solid.right) {
                continue;
              }
              if (velocityY >= 0 &&
                  beforeY.bottom <= solid.top + .00001 &&
                  nextY + height >= solid.top &&
                  (contact == null || solid.top < contact.top)) {
                nextY = solid.top - height;
                contact = solid;
              } else if (velocityY < 0 &&
                  beforeY.top >= solid.bottom - .00001 &&
                  nextY <= solid.bottom &&
                  (contact == null || solid.bottom > contact.bottom)) {
                nextY = solid.bottom;
                contact = solid;
              }
            }

            player = Rect.fromLTWH(nextX, nextY, width, height);
            if (contact != null) {
              if (contact == to && velocityY >= 0) landed = true;
              if (landed) break;
              if (contact == from && initialVelocity == 0) {
                velocityY = 0;
                grounded = true;
                continue;
              }
              break;
            }
            grounded = false;
            if (player.top > 245 || player.left > to.right) break;
          }
          if (landed) return true;
        }
      }
    }
    return false;
  }

  static bool canTraverseRoute(List<Rect> route, Iterable<Rect> surfaces) {
    if (route.length < 2) return false;
    final allSurfaces = surfaces.toList();
    for (var i = 1; i < route.length; i++) {
      if (!canJumpBetween(route[i - 1], route[i], allSurfaces)) return false;
    }
    return true;
  }
}

class MovingPlatformPlan {
  const MovingPlatformPlan(
    this.rect,
    this.travel, {
    this.period = 3.2,
    this.phase = 0,
    this.activePeriod = 0,
    this.activeDuration = 0,
  });

  final Rect rect;
  final Offset travel;
  final double period;
  final double phase;
  final double activePeriod;
  final double activeDuration;

  Rect positionAt(double time, {double offsetX = 0}) {
    final progress = (1 - math.cos((time + phase) * math.pi * 2 / period)) / 2;
    return rect.shift(
      Offset(offsetX + travel.dx * progress, travel.dy * progress),
    );
  }

  bool activeAt(double time) {
    if (activePeriod <= 0) return true;
    final cycle = (time + phase) % activePeriod;
    return cycle < activeDuration;
  }
}

class RisingTrapPlan {
  const RisingTrapPlan(
    this.x, {
    this.width = 24,
    this.height = 42,
    this.period = 3.1,
    this.warning = .8,
    this.active = .55,
    this.phase = 0,
  });

  final double x;
  final double width;
  final double height;
  final double period;
  final double warning;
  final double active;
  final double phase;

  double get _cycleDuration => math.max(period, warning + active);

  bool warningAt(double time) => (time + phase) % _cycleDuration < warning;

  bool activeAt(double time) {
    final cycle = (time + phase) % _cycleDuration;
    return cycle >= warning && cycle < warning + active;
  }

  Rect hazardAt(double time, {double offsetX = 0, double floor = 183}) =>
      Rect.fromLTWH(
        x + offsetX,
        floor - height,
        width,
        activeAt(time) ? height : 0,
      );
}

class CourseShooterPlan {
  const CourseShooterPlan(
    this.x,
    this.floor, {
    this.interval = 2.4,
    this.range = 190,
    this.speed = 100,
    this.enemy = FoodEnemy.chili,
  });

  final double x;
  final double floor;
  final double interval;
  final double range;
  final double speed;
  final FoodEnemy enemy;
}

class CourseCannonPlan {
  const CourseCannonPlan({
    required this.x,
    required this.laneY,
    this.direction = -1,
    this.interval = 2.8,
    this.speed = 142,
    this.range = 210,
    this.phase = 0,
  });

  final double x;
  final double laneY;
  final int direction;
  final double interval;
  final double speed;
  final double range;
  final double phase;
}

class CoursePickupPlan {
  const CoursePickupPlan(this.rect, {this.heart = false});

  final Rect rect;
  final bool heart;
}

class HazardVolumePlan {
  const HazardVolumePlan(this.rect);

  final Rect rect;
}

class CourseSpringPlan {
  const CourseSpringPlan(this.rect, {this.impulse = 410});

  final Rect rect;
  final double impulse;
}

enum SegmentKind { rest, steps, pantry, patrol, gap, ridge, loose, gauntlet }

class SegmentPlan {
  const SegmentPlan(
    this.kind,
    this.ground, {
    this.ledges = const [],
    this.enemies = const [],
    this.boxes = const [],
    this.movingPlatforms = const [],
    this.risingTraps = const [],
    this.shooters = const [],
    this.cannons = const [],
    this.hazardVolumes = const [],
    this.springs = const [],
    this.tunnelRoofs = const [],
    this.pickups = const [],
    this.loose,
    this.routeLabel,
    this.sectionTitle,
    this.puzzleKind,
    this.dynamicBossPlatforms = false,
  });

  static const width = 384.0;
  static const floor = 183.0;
  static const full = Rect.fromLTWH(0, floor, width, 33);

  final SegmentKind kind;
  final List<Rect> ground;
  final List<Rect> ledges;
  final List<CourseEnemy> enemies;
  final List<CourseBox> boxes;
  final List<MovingPlatformPlan> movingPlatforms;
  final List<RisingTrapPlan> risingTraps;
  final List<CourseShooterPlan> shooters;
  final List<CourseCannonPlan> cannons;
  final List<HazardVolumePlan> hazardVolumes;
  final List<CourseSpringPlan> springs;
  final List<Rect> tunnelRoofs;
  final List<CoursePickupPlan> pickups;
  final Rect? loose;
  final String? routeLabel;
  final String? sectionTitle;
  final PuzzleKind? puzzleKind;
  final bool dynamicBossPlatforms;

  static SegmentPlan forWorld(AdventureWorld world) => switch (world) {
    AdventureWorld.valley => _valleyRoute,
    AdventureWorld.forest => _forestRoute,
    AdventureWorld.volcano => _volcanoRoute,
    AdventureWorld.ice => _iceRoute,
    AdventureWorld.factory => _factoryRoute,
    AdventureWorld.night => _nightRoute,
  };

  static const _valleyRoute = SegmentPlan(
    SegmentKind.ridge,
    [Rect.fromLTWH(0, floor, 94, 33), Rect.fromLTWH(290, floor, 94, 33)],
    ledges: [
      Rect.fromLTWH(84, 153, 48, 12),
      Rect.fromLTWH(133, 129, 48, 12),
      Rect.fromLTWH(182, 105, 50, 12),
      Rect.fromLTWH(231, 129, 47, 12),
      Rect.fromLTWH(273, 153, 38, 12),
    ],
    enemies: [
      (left: 190, right: 216, floor: 105, pickle: false),
      (left: 310, right: 338, floor: floor, pickle: false),
    ],
    boxes: [
      (x: 198, y: 45, floor: 105, power: 0),
      (x: 248, y: 91, floor: 129, power: -1),
    ],
    movingPlatforms: [
      MovingPlatformPlan(
        Rect.fromLTWH(98, 170, 44, 8),
        Offset(70, 0),
        period: 4.2,
      ),
      MovingPlatformPlan(
        Rect.fromLTWH(179, 170, 44, 8),
        Offset(70, 0),
        period: 4.2,
        phase: 2.1,
      ),
    ],
    springs: [CourseSpringPlan(Rect.fromLTWH(198, 97, 18, 8))],
    routeLabel: 'Doble ruta: puente o tejados',
  );

  static const _forestRoute = SegmentPlan(
    SegmentKind.steps,
    [Rect.fromLTWH(0, floor, 110, 33), Rect.fromLTWH(247, floor, 137, 33)],
    ledges: [Rect.fromLTWH(108, 159, 48, 12), Rect.fromLTWH(157, 141, 50, 12)],
    enemies: [(left: 171, right: 191, floor: 141, pickle: true)],
    boxes: [(x: 176, y: 81, floor: 141, power: 2)],
    risingTraps: [
      RisingTrapPlan(78, phase: 0),
      RisingTrapPlan(220, phase: 1.15),
    ],
    shooters: [
      CourseShooterPlan(281, floor, enemy: FoodEnemy.carrot, interval: 2.7),
    ],
    routeLabel: 'Jardín: lee las raíces y semillas',
  );

  static const _volcanoRoute = SegmentPlan(
    SegmentKind.loose,
    [Rect.fromLTWH(0, floor, 62, 33), Rect.fromLTWH(322, floor, 62, 33)],
    ledges: [Rect.fromLTWH(222, 120, 54, 9)],
    boxes: [(x: 239, y: 78, floor: 120, power: 1)],
    movingPlatforms: [
      MovingPlatformPlan(
        Rect.fromLTWH(63, 156, 46, 8),
        Offset(38, 0),
        period: 4.2,
      ),
      MovingPlatformPlan(
        Rect.fromLTWH(128, 133, 48, 8),
        Offset(0, 22),
        period: 3.8,
      ),
      MovingPlatformPlan(
        Rect.fromLTWH(194, 145, 48, 8),
        Offset(26, -20),
        period: 4.0,
      ),
      MovingPlatformPlan(
        Rect.fromLTWH(268, 151, 48, 8),
        Offset(30, 0),
        period: 3.2,
      ),
    ],
    risingTraps: [
      RisingTrapPlan(181, width: 18, period: 3.8, warning: .75, active: .45),
    ],
    shooters: [
      CourseShooterPlan(248, 120, enemy: FoodEnemy.pepper, interval: 2.9),
    ],
    hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(62, 183, 260, 33))],
    routeLabel: 'Océano: cruza sobre las balsas móviles',
  );

  static const _iceRoute = SegmentPlan(
    SegmentKind.gap,
    [Rect.fromLTWH(0, floor, 66, 33), Rect.fromLTWH(320, floor, 64, 33)],
    ledges: [
      Rect.fromLTWH(64, 158, 44, 10),
      Rect.fromLTWH(109, 135, 44, 10),
      Rect.fromLTWH(154, 112, 60, 10),
      Rect.fromLTWH(218, 91, 48, 10),
      Rect.fromLTWH(267, 117, 50, 10),
      Rect.fromLTWH(318, 146, 34, 10),
    ],
    enemies: [(left: 230, right: 252, floor: 91, pickle: false)],
    boxes: [(x: 180, y: 43, floor: 112, power: 0)],
    routeLabel: 'Montaña: escalada diagonal obligatoria',
  );

  static const _factoryRoute = SegmentPlan(
    SegmentKind.patrol,
    [Rect.fromLTWH(0, floor, 82, 33), Rect.fromLTWH(318, floor, 66, 33)],
    ledges: [Rect.fromLTWH(271, 143, 48, 10)],
    enemies: [(left: 282, right: 306, floor: 143, pickle: true)],
    boxes: [(x: 290, y: 83, floor: 143, power: 0)],
    movingPlatforms: [
      MovingPlatformPlan(
        Rect.fromLTWH(81, 155, 48, 9),
        Offset(0, -35),
        period: 3.8,
      ),
      MovingPlatformPlan(
        Rect.fromLTWH(151, 128, 50, 9),
        Offset(38, 0),
        period: 3.4,
        phase: 1.2,
      ),
      MovingPlatformPlan(
        Rect.fromLTWH(230, 151, 48, 9),
        Offset(24, 0),
        period: 3.1,
      ),
    ],
    risingTraps: [RisingTrapPlan(212, phase: 1.3)],
    shooters: [CourseShooterPlan(294, 143, enemy: FoodEnemy.fork)],
    routeLabel: 'Fábrica: ascensor, cinta y prensa',
  );

  static const _nightRoute = SegmentPlan(
    SegmentKind.ridge,
    [Rect.fromLTWH(0, floor, 71, 33), Rect.fromLTWH(315, floor, 69, 33)],
    ledges: [Rect.fromLTWH(260, 151, 46, 8)],
    boxes: [(x: 265, y: 91, floor: 151, power: 2)],
    movingPlatforms: [
      MovingPlatformPlan(
        Rect.fromLTWH(76, 158, 48, 8),
        Offset(22, -9),
        period: 2.8,
        activePeriod: 3.4,
        activeDuration: 2.55,
      ),
      MovingPlatformPlan(
        Rect.fromLTWH(146, 137, 48, 8),
        Offset(0, 23),
        period: 3.1,
        phase: .8,
        activePeriod: 3.4,
        activeDuration: 2.55,
      ),
      MovingPlatformPlan(
        Rect.fromLTWH(219, 154, 48, 8),
        Offset(30, -12),
        period: 3.3,
        phase: 1.6,
        activePeriod: 3.4,
        activeDuration: 2.55,
      ),
    ],
    risingTraps: [RisingTrapPlan(278, phase: 1.4)],
    shooters: [
      CourseShooterPlan(245, 112, enemy: FoodEnemy.bat, interval: 2.3),
    ],
    routeLabel: 'Fortaleza: precisión entre plataformas intermitentes',
  );

  static const levelOneBossIndex = 42;
  static const levelOne = <SegmentPlan>[
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 132, 33), Rect.fromLTWH(249, floor, 135, 33)],
      ledges: [
        Rect.fromLTWH(116, 154, 43, 10),
        Rect.fromLTWH(164, 132, 43, 10),
        Rect.fromLTWH(212, 154, 42, 10),
      ],
      enemies: [(left: 292, right: 324, floor: floor, pickle: false)],
      boxes: [(x: 173, y: 72, floor: 132, power: 0)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(220, 130, 14, 14))],
      sectionTitle: 'ENTRADA AL VALLE',
      routeLabel: 'Cruza los tejados para evitar el suelo ocupado',
    ),
    SegmentPlan(
      SegmentKind.steps,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(81, 158, 45, 25),
        Rect.fromLTWH(158, 134, 54, 12),
        Rect.fromLTWH(248, 151, 46, 12),
      ],
      enemies: [(left: 180, right: 202, floor: 134, pickle: true)],
      boxes: [
        (x: 95, y: 98, floor: 158, power: -1),
        (x: 171, y: 74, floor: 134, power: 2),
      ],
      springs: [CourseSpringPlan(Rect.fromLTWH(271, 143, 18, 8), impulse: 410)],
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [Rect.fromLTWH(0, floor, 92, 33), Rect.fromLTWH(306, floor, 78, 33)],
      ledges: [
        Rect.fromLTWH(73, 158, 46, 10),
        Rect.fromLTWH(119, 134, 48, 10),
        Rect.fromLTWH(170, 110, 50, 10),
        Rect.fromLTWH(223, 134, 46, 10),
        Rect.fromLTWH(269, 158, 42, 10),
      ],
      enemies: [
        (left: 182, right: 205, floor: 110, pickle: false),
        (left: 325, right: 347, floor: floor, pickle: true),
      ],
      boxes: [(x: 187, y: 50, floor: 110, power: -1)],
      routeLabel: 'Escalera de hamburguesas con un bloque sobre el enemigo',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 126, 33), Rect.fromLTWH(266, floor, 118, 33)],
      ledges: [
        Rect.fromLTWH(111, 157, 48, 10),
        Rect.fromLTWH(160, 133, 50, 10),
        Rect.fromLTWH(212, 157, 55, 10),
      ],
      enemies: [(left: 175, right: 198, floor: 133, pickle: true)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(212, 146, 44, 8),
          Offset(0, -22),
          period: 3.8,
          phase: 1.4,
        ),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(126, floor, 140, 33))],
      routeLabel: 'Baja por los escalones o espera el ascensor',
    ),
    SegmentPlan(
      SegmentKind.patrol,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(116, 151, 44, 12),
        Rect.fromLTWH(211, 140, 42, 12),
      ],
      enemies: [
        (left: 58, right: 84, floor: floor, pickle: false),
        (left: 221, right: 244, floor: 140, pickle: true),
      ],
      boxes: [(x: 129, y: 91, floor: 151, power: 1)],
      routeLabel: 'Descanso breve tras despejar dos alturas',
    ),
    SegmentPlan(
      SegmentKind.rest,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [Rect.fromLTWH(174, 151, 52, 12)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(195, 126, 14, 14), heart: true)],
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 79, 33), Rect.fromLTWH(327, floor, 57, 33)],
      ledges: [
        Rect.fromLTWH(66, 160, 45, 10),
        Rect.fromLTWH(111, 137, 46, 10),
        Rect.fromLTWH(158, 113, 48, 10),
        Rect.fromLTWH(207, 89, 49, 10),
        Rect.fromLTWH(257, 113, 43, 10),
        Rect.fromLTWH(299, 137, 34, 10),
      ],
      enemies: [(left: 219, right: 241, floor: 89, pickle: true)],
      boxes: [(x: 220, y: 29, floor: 89, power: 0)],
      sectionTitle: 'LAS TORRES DE PAN',
      routeLabel: 'Escala en diagonal: el valle no tiene suelo continuo',
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [Rect.fromLTWH(0, floor, 61, 33), Rect.fromLTWH(331, floor, 53, 33)],
      ledges: [
        Rect.fromLTWH(48, 159, 47, 10),
        Rect.fromLTWH(95, 136, 50, 10),
        Rect.fromLTWH(145, 112, 52, 10),
        Rect.fromLTWH(198, 136, 49, 10),
        Rect.fromLTWH(247, 159, 47, 10),
        Rect.fromLTWH(294, 145, 40, 10),
      ],
      enemies: [
        (left: 156, right: 180, floor: 112, pickle: false),
        (left: 270, right: 290, floor: 159, pickle: true),
      ],
      boxes: [(x: 159, y: 52, floor: 112, power: -1)],
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 70, 33), Rect.fromLTWH(320, floor, 64, 33)],
      ledges: [
        Rect.fromLTWH(57, 158, 43, 9),
        Rect.fromLTWH(113, 145, 43, 9),
        Rect.fromLTWH(172, 132, 44, 9),
        Rect.fromLTWH(232, 145, 44, 9),
        Rect.fromLTWH(283, 158, 43, 9),
      ],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(44, 150, 44, 8),
          Offset(22, -9),
          period: 3.4,
          phase: .7,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(220, 135, 44, 8),
          Offset(22, 0),
          period: 3.8,
          phase: 1.3,
        ),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(70, floor, 250, 33))],
      routeLabel: 'Dos ascensores en fases distintas cruzan la salsa',
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [Rect.fromLTWH(0, floor, 72, 33), Rect.fromLTWH(316, floor, 68, 33)],
      ledges: [
        Rect.fromLTWH(59, 159, 47, 10),
        Rect.fromLTWH(106, 135, 48, 10),
        Rect.fromLTWH(155, 111, 49, 10),
        Rect.fromLTWH(207, 135, 49, 10),
        Rect.fromLTWH(258, 159, 47, 10),
        Rect.fromLTWH(303, 150, 25, 10),
      ],
      enemies: [(left: 166, right: 191, floor: 111, pickle: true)],
      boxes: [(x: 167, y: 51, floor: 111, power: 2)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(231, 110, 14, 14))],
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 84, 33), Rect.fromLTWH(307, floor, 77, 33)],
      ledges: [
        Rect.fromLTWH(72, 157, 42, 10),
        Rect.fromLTWH(122, 135, 46, 10),
        Rect.fromLTWH(174, 113, 46, 10),
        Rect.fromLTWH(225, 135, 46, 10),
        Rect.fromLTWH(275, 157, 42, 10),
      ],
      risingTraps: [RisingTrapPlan(190, phase: 1.1, warning: .95)],
      enemies: [(left: 238, right: 260, floor: 135, pickle: false)],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(84, floor, 223, 33))],
      routeLabel: 'Raíces señalizadas abajo: salta o espera el suelo seguro',
    ),
    SegmentPlan(
      SegmentKind.steps,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(92, 157, 47, 10),
        Rect.fromLTWH(148, 135, 48, 10),
        Rect.fromLTWH(215, 148, 46, 10),
      ],
      enemies: [
        (left: 163, right: 185, floor: 135, pickle: false),
        (left: 303, right: 328, floor: floor, pickle: true),
      ],
      springs: [CourseSpringPlan(Rect.fromLTWH(111, 149, 18, 8), impulse: 430)],
      boxes: [(x: 159, y: 75, floor: 135, power: -1)],
    ),
    SegmentPlan(
      SegmentKind.pantry,
      [Rect.fromLTWH(0, floor, 384, 33)],
      enemies: [(left: 263, right: 283, floor: floor, pickle: true)],
      sectionTitle: 'EL PASO DE LAS TORRES',
      routeLabel: 'Golpea el bloque y alcanza la recompensa antes de 5 s',
      puzzleKind: PuzzleKind.timed,
    ),
    SegmentPlan(
      SegmentKind.rest,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [Rect.fromLTWH(172, 157, 42, 10)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(187, 131, 14, 14))],
    ),
    SegmentPlan(
      SegmentKind.patrol,
      [Rect.fromLTWH(0, floor, 384, 33)],
      tunnelRoofs: [Rect.fromLTWH(69, 129, 231, 21)],
      cannons: [
        CourseCannonPlan(
          x: 329,
          laneY: 154,
          direction: -1,
          interval: 2.7,
          speed: 142,
          range: 235,
          phase: 1.4,
        ),
      ],
      sectionTitle: 'LOS TÚNELES DE LOS CAÑONES',
      routeLabel: 'Agáchate bajo el techo para cruzar la línea de fuego',
    ),
    SegmentPlan(
      SegmentKind.patrol,
      [Rect.fromLTWH(0, floor, 384, 33)],
      tunnelRoofs: [Rect.fromLTWH(43, 129, 213, 21)],
      cannons: [
        CourseCannonPlan(
          x: 294,
          laneY: 154,
          direction: -1,
          interval: 2.45,
          speed: 154,
          range: 252,
          phase: .45,
        ),
      ],
      shooters: [CourseShooterPlan(352, 132, enemy: FoodEnemy.carrot)],
      routeLabel: 'El cañón cubre el túnel; el tirador cubre la salida',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 219, 33), Rect.fromLTWH(296, floor, 88, 33)],
      tunnelRoofs: [Rect.fromLTWH(48, 129, 150, 21)],
      cannons: [
        CourseCannonPlan(
          x: 203,
          laneY: 154,
          direction: 1,
          interval: 2.9,
          speed: 142,
          range: 185,
          phase: 1.7,
        ),
      ],
      ledges: [Rect.fromLTWH(225, 155, 40, 9)],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(219, floor, 77, 33))],
      routeLabel: 'Agáchate y después salta el hueco de salida',
    ),
    SegmentPlan(
      SegmentKind.steps,
      [Rect.fromLTWH(0, floor, 97, 33), Rect.fromLTWH(282, floor, 102, 33)],
      ledges: [
        Rect.fromLTWH(85, 159, 47, 10),
        Rect.fromLTWH(135, 136, 50, 10),
        Rect.fromLTWH(187, 112, 50, 10),
        Rect.fromLTWH(239, 136, 45, 10),
      ],
      enemies: [
        (left: 194, right: 218, floor: 112, pickle: true),
        (left: 309, right: 331, floor: floor, pickle: false),
      ],
      boxes: [(x: 202, y: 52, floor: 112, power: 1)],
      routeLabel: 'Salida al aire libre: combate en dos alturas',
    ),
    SegmentPlan(
      SegmentKind.patrol,
      [Rect.fromLTWH(0, floor, 384, 33)],
      tunnelRoofs: [Rect.fromLTWH(83, 129, 238, 21)],
      cannons: [
        CourseCannonPlan(
          x: 36,
          laneY: 154,
          direction: 1,
          interval: 2.65,
          speed: 150,
          range: 250,
          phase: 2.0,
        ),
      ],
      ledges: [Rect.fromLTWH(146, 153, 43, 10)],
      enemies: [(left: 253, right: 273, floor: floor, pickle: true)],
      routeLabel: 'El túnel se cruza agachado en sentido contrario',
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [Rect.fromLTWH(0, floor, 83, 33), Rect.fromLTWH(301, floor, 83, 33)],
      ledges: [
        Rect.fromLTWH(70, 159, 44, 10),
        Rect.fromLTWH(117, 137, 46, 10),
        Rect.fromLTWH(166, 115, 48, 10),
        Rect.fromLTWH(216, 137, 44, 10),
        Rect.fromLTWH(262, 159, 42, 10),
      ],
      springs: [CourseSpringPlan(Rect.fromLTWH(184, 107, 17, 8), impulse: 420)],
      enemies: [(left: 226, right: 246, floor: 137, pickle: false)],
      boxes: [(x: 174, y: 55, floor: 115, power: -1)],
    ),
    SegmentPlan(
      SegmentKind.rest,
      [Rect.fromLTWH(0, floor, 384, 33)],
      sectionTitle: 'EL PUENTE DE SALSA',
      pickups: [CoursePickupPlan(Rect.fromLTWH(181, 154, 14, 14))],
      routeLabel: 'Asegura el paso antes del río de salsa',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 51, 33), Rect.fromLTWH(339, floor, 45, 33)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(61, 155, 46, 9),
          Offset(30, 0),
          period: 4.1,
          phase: .5,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(145, 134, 48, 9),
          Offset(0, 20),
          period: 3.8,
          phase: 1.3,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(232, 151, 48, 9),
          Offset(32, -4),
          period: 4.4,
          phase: 2.1,
        ),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(51, floor, 288, 33))],
      enemies: [(left: 348, right: 369, floor: floor, pickle: false)],
      routeLabel: 'Tres balsas obligatorias; las plataformas te transportan',
    ),
    SegmentPlan(
      SegmentKind.loose,
      [Rect.fromLTWH(0, floor, 73, 33), Rect.fromLTWH(319, floor, 65, 33)],
      ledges: [
        Rect.fromLTWH(62, 157, 43, 9),
        Rect.fromLTWH(217, 150, 45, 9),
        Rect.fromLTWH(273, 160, 48, 9),
      ],
      loose: Rect.fromLTWH(143, 151, 42, 8),
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(106, 140, 45, 8),
          Offset(23, -10),
          period: 3.7,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(181, 130, 46, 8),
          Offset(26, 12),
          period: 3.9,
          phase: 1.4,
        ),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(73, floor, 246, 33))],
      routeLabel: 'El pan se hunde al pisarlo; salta a la balsa siguiente',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 48, 33), Rect.fromLTWH(344, floor, 40, 33)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(60, 151, 46, 9),
          Offset(0, -18),
          period: 3.4,
          phase: .4,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(135, 136, 47, 9),
          Offset(24, 0),
          period: 4.1,
          phase: 1.1,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(225, 147, 46, 9),
          Offset(0, 18),
          period: 3.6,
          phase: 2.3,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(282, 157, 46, 9),
          Offset(17, -8),
          period: 3.9,
          phase: .7,
        ),
      ],
      risingTraps: [RisingTrapPlan(196, phase: 1.2, warning: 1.0)],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(48, floor, 296, 33))],
      routeLabel: 'La raíz emerge con aviso; cambia de balsa para evitarla',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 66, 33), Rect.fromLTWH(322, floor, 62, 33)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(77, 154, 47, 9),
          Offset(25, 0),
          period: 4.2,
          phase: .8,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(164, 133, 47, 9),
          Offset(0, 22),
          period: 4.0,
          phase: 2.1,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(247, 151, 47, 9),
          Offset(26, 0),
          period: 3.8,
          phase: .2,
        ),
      ],
      shooters: [
        CourseShooterPlan(296, 119, enemy: FoodEnemy.pepper, interval: 3),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(66, floor, 256, 33))],
      pickups: [CoursePickupPlan(Rect.fromLTWH(182, 98, 14, 14), heart: true)],
      routeLabel: 'El tirador vigila desde arriba: alterna salto y cobertura',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 92, 33), Rect.fromLTWH(300, floor, 84, 33)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(102, 151, 46, 9),
          Offset(18, -12),
          period: 3.8,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(183, 138, 47, 9),
          Offset(25, 0),
          period: 4.2,
          phase: 1.4,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(254, 155, 46, 9),
          Offset(0, -18),
          period: 3.7,
          phase: .8,
        ),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(92, floor, 208, 33))],
      routeLabel: 'Cruza por arriba de la corriente; no hay suelo firme',
    ),
    SegmentPlan(
      SegmentKind.rest,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [Rect.fromLTWH(171, 157, 43, 9)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(186, 131, 14, 14))],
      routeLabel: 'Descanso en tierra firme tras la corriente',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 58, 33), Rect.fromLTWH(332, floor, 52, 33)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(68, 155, 45, 9),
          Offset(30, -4),
          period: 4.1,
          phase: 1.0,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(144, 136, 47, 9),
          Offset(0, 17),
          period: 3.5,
          phase: .3,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(224, 148, 47, 9),
          Offset(24, -12),
          period: 4.2,
          phase: 1.7,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(287, 157, 45, 9),
          Offset(18, 0),
          period: 3.8,
          phase: .4,
        ),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(58, floor, 274, 33))],
      risingTraps: [RisingTrapPlan(210, phase: 2.2, warning: 1.0)],
      routeLabel: 'Último puente: plataforma horizontal sobre raíz alternante',
    ),
    SegmentPlan(
      SegmentKind.steps,
      [Rect.fromLTWH(0, floor, 112, 33), Rect.fromLTWH(272, floor, 112, 33)],
      ledges: [
        Rect.fromLTWH(98, 158, 43, 10),
        Rect.fromLTWH(146, 136, 44, 10),
        Rect.fromLTWH(196, 114, 46, 10),
        Rect.fromLTWH(242, 136, 43, 10),
      ],
      enemies: [
        (left: 205, right: 229, floor: 114, pickle: true),
        (left: 308, right: 331, floor: floor, pickle: false),
      ],
      boxes: [(x: 207, y: 54, floor: 114, power: 0)],
      sectionTitle: 'EL PUENTE DEL MOLINO',
      routeLabel: 'Escalón ascendente, enemigo elevado y salida a la fortaleza',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 81, 33), Rect.fromLTWH(307, floor, 77, 33)],
      ledges: [
        Rect.fromLTWH(67, 159, 44, 10),
        Rect.fromLTWH(115, 137, 45, 10),
        Rect.fromLTWH(163, 115, 46, 10),
        Rect.fromLTWH(213, 137, 46, 10),
        Rect.fromLTWH(262, 159, 46, 10),
      ],
      enemies: [(left: 174, right: 198, floor: 115, pickle: false)],
      shooters: [
        CourseShooterPlan(284, 141, enemy: FoodEnemy.chili, interval: 3.1),
      ],
      risingTraps: [RisingTrapPlan(230, phase: .8, warning: 1.0)],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(81, floor, 226, 33))],
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(87, 157, 44, 10),
        Rect.fromLTWH(147, 135, 47, 10),
        Rect.fromLTWH(225, 152, 47, 10),
      ],
      enemies: [
        (left: 164, right: 186, floor: 135, pickle: true),
        (left: 290, right: 313, floor: floor, pickle: false),
      ],
      boxes: [(x: 160, y: 75, floor: 135, power: -1)],
      routeLabel: 'Patrulla a nivel del suelo y en la ruta alta',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 61, 33), Rect.fromLTWH(321, floor, 63, 33)],
      ledges: [
        Rect.fromLTWH(50, 159, 44, 10),
        Rect.fromLTWH(101, 138, 45, 10),
        Rect.fromLTWH(151, 117, 46, 10),
        Rect.fromLTWH(203, 138, 46, 10),
        Rect.fromLTWH(255, 159, 44, 10),
        Rect.fromLTWH(295, 154, 29, 10),
      ],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(249, 130, 46, 8),
          Offset(0, 18),
          period: 3.7,
          activePeriod: 3.1,
          activeDuration: 2.45,
        ),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(61, floor, 260, 33))],
      routeLabel: 'Plataforma que cae: no esperes sobre el pan',
    ),
    SegmentPlan(
      SegmentKind.steps,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(112, 158, 45, 10),
        Rect.fromLTWH(170, 136, 45, 10),
        Rect.fromLTWH(231, 151, 45, 10),
      ],
      enemies: [(left: 181, right: 205, floor: 136, pickle: false)],
      risingTraps: [RisingTrapPlan(249, phase: 1.7, warning: 1.05)],
      boxes: [(x: 182, y: 76, floor: 136, power: 2)],
      routeLabel: 'Rompe la embestida del enemigo con un salto medido',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 72, 33), Rect.fromLTWH(316, floor, 68, 33)],
      ledges: [
        Rect.fromLTWH(60, 159, 44, 10),
        Rect.fromLTWH(111, 137, 46, 10),
        Rect.fromLTWH(164, 115, 48, 10),
        Rect.fromLTWH(222, 137, 47, 10),
        Rect.fromLTWH(271, 159, 45, 10),
      ],
      springs: [CourseSpringPlan(Rect.fromLTWH(178, 107, 18, 8), impulse: 430)],
      enemies: [(left: 230, right: 252, floor: 137, pickle: true)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(180, 77, 14, 14), heart: true)],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(72, floor, 244, 33))],
      routeLabel: 'Resorte opcional: corazón en la ruta aérea de riesgo',
    ),
    SegmentPlan(
      SegmentKind.rest,
      [Rect.fromLTWH(0, floor, 384, 33)],
      enemies: [(left: 272, right: 298, floor: floor, pickle: false)],
      sectionTitle: 'LA FORTALEZA DE MOSTAZA',
      routeLabel: 'Descanso y última guardia antes de la puerta',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 93, 33), Rect.fromLTWH(291, floor, 93, 33)],
      ledges: [
        Rect.fromLTWH(80, 158, 44, 10),
        Rect.fromLTWH(128, 136, 45, 10),
        Rect.fromLTWH(177, 114, 47, 10),
        Rect.fromLTWH(229, 136, 44, 10),
        Rect.fromLTWH(273, 158, 43, 10),
      ],
      enemies: [
        (left: 187, right: 210, floor: 114, pickle: true),
        (left: 304, right: 328, floor: floor, pickle: false),
      ],
      boxes: [(x: 192, y: 54, floor: 114, power: -1)],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(93, floor, 198, 33))],
      routeLabel: 'Sube sobre la salsa mientras dos guardias cubren la salida',
    ),
    SegmentPlan(
      SegmentKind.gauntlet,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(89, 157, 46, 10),
        Rect.fromLTWH(161, 133, 47, 10),
        Rect.fromLTWH(251, 151, 45, 10),
      ],
      enemies: [
        (left: 110, right: 132, floor: 157, pickle: true),
        (left: 173, right: 197, floor: 133, pickle: false),
        (left: 305, right: 328, floor: floor, pickle: true),
      ],
      shooters: [
        CourseShooterPlan(351, 132, enemy: FoodEnemy.carrot, interval: 3.2),
      ],
      risingTraps: [RisingTrapPlan(233, phase: 1.2, warning: 1.0)],
      routeLabel: 'Tres alturas: elimina o esquiva antes de avanzar',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 78, 33), Rect.fromLTWH(305, floor, 79, 33)],
      ledges: [
        Rect.fromLTWH(67, 158, 45, 10),
        Rect.fromLTWH(119, 136, 47, 10),
        Rect.fromLTWH(173, 114, 47, 10),
        Rect.fromLTWH(225, 136, 46, 10),
        Rect.fromLTWH(272, 158, 44, 10),
      ],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(220, 124, 45, 8),
          Offset(17, 0),
          period: 3.5,
        ),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(78, floor, 227, 33))],
      routeLabel: 'El puente colgante obliga a cruzar por las plataformas',
    ),
    SegmentPlan(
      SegmentKind.gauntlet,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(119, 157, 46, 10),
        Rect.fromLTWH(174, 135, 48, 10),
        Rect.fromLTWH(228, 157, 42, 10),
      ],
      enemies: [(left: 180, right: 204, floor: 135, pickle: true)],
      boxes: [(x: 180, y: 75, floor: 135, power: -1)],
      routeLabel: 'La puerta es obligatoria: golpea el interruptor desde abajo',
      puzzleKind: PuzzleKind.switchDoor,
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(102, 157, 43, 10),
        Rect.fromLTWH(159, 135, 45, 10),
        Rect.fromLTWH(224, 152, 46, 10),
      ],
      enemies: [(left: 172, right: 195, floor: 135, pickle: false)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(114, 130, 14, 14), heart: true)],
      routeLabel: 'La salida de la fortaleza guarda una vida en el tejado',
    ),
    SegmentPlan(
      SegmentKind.rest,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [Rect.fromLTWH(173, 156, 48, 10)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(190, 130, 14, 14), heart: true)],
      routeLabel: 'Punto de control y provisiones antes del Rey Hamburguesa',
    ),
    SegmentPlan(
      SegmentKind.gauntlet,
      [Rect.fromLTWH(0, floor, 384, 33)],
      enemies: [(left: 289, right: 315, floor: floor, pickle: true)],
      boxes: [(x: 175, y: 110, floor: floor, power: 0)],
    ),
  ];

  static const valleyArena = SegmentPlan(
    SegmentKind.ridge,
    [full],
    ledges: [
      Rect.fromLTWH(69, 154, 49, 9),
      Rect.fromLTWH(137, 132, 49, 9),
      Rect.fromLTWH(205, 111, 49, 9),
      Rect.fromLTWH(273, 133, 49, 9),
    ],
    dynamicBossPlatforms: true,
    routeLabel: 'Rey Hamburguesa: salta las ondas y pisa desde arriba',
  );

  static const catalog = [
    SegmentPlan(SegmentKind.rest, [full]),
    SegmentPlan(
      SegmentKind.steps,
      [full],
      ledges: [
        Rect.fromLTWH(105, 158, 35, 25),
        Rect.fromLTWH(169, 132, 76, 13),
        Rect.fromLTWH(266, 153, 32, 12),
      ],
    ),
    SegmentPlan(
      SegmentKind.pantry,
      [full],
      ledges: [Rect.fromLTWH(186, 150, 55, 13)],
      boxes: [
        (x: 94, y: 110, floor: floor, power: -1),
        (x: 201, y: 80, floor: 150, power: 0),
        (x: 278, y: 110, floor: floor, power: 1),
      ],
    ),
    SegmentPlan(
      SegmentKind.patrol,
      [full],
      enemies: [
        (left: 108, right: 142, floor: floor, pickle: false),
        (left: 245, right: 284, floor: floor, pickle: true),
      ],
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 155, 33), Rect.fromLTWH(187, floor, 197, 33)],
      boxes: [(x: 269, y: 110, floor: floor, power: -1)],
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [full],
      ledges: [
        Rect.fromLTWH(95, 151, 40, 32),
        Rect.fromLTWH(156, 125, 72, 16),
        Rect.fromLTWH(261, 149, 45, 12),
      ],
      enemies: [(left: 167, right: 201, floor: 125, pickle: true)],
      boxes: [(x: 195, y: 65, floor: 125, power: 2)],
    ),
    SegmentPlan(
      SegmentKind.loose,
      [Rect.fromLTWH(0, floor, 170, 33), Rect.fromLTWH(209, floor, 175, 33)],
      loose: Rect.fromLTWH(174, 155, 31, 7),
      ledges: [Rect.fromLTWH(237, 148, 53, 12)],
    ),
    SegmentPlan(
      SegmentKind.gauntlet,
      [Rect.fromLTWH(0, floor, 166, 33), Rect.fromLTWH(204, floor, 180, 33)],
      ledges: [
        Rect.fromLTWH(100, 157, 31, 11),
        Rect.fromLTWH(220, 150, 48, 13),
      ],
      enemies: [
        (left: 92, right: 129, floor: floor, pickle: false),
        (left: 280, right: 309, floor: floor, pickle: true),
      ],
    ),
  ];
}

class CourseGenerator {
  CourseGenerator(int seed) : _random = math.Random(seed);

  final math.Random _random;
  SegmentKind? last;
  int _streak = 0;

  static int difficulty(int meters) => 1 + math.min(7, meters ~/ 250);

  SegmentPlan next(int difficulty) {
    final maxIndex = switch (difficulty) {
      1 => 3,
      2 => 4,
      3 => 5,
      4 => 6,
      _ => 7,
    };
    final options = [
      for (var i = 0; i <= maxIndex; i++)
        if (SegmentPlan.catalog[i].kind != last &&
            (_streak < 3 || i.isEven && i <= 2))
          SegmentPlan.catalog[i],
    ];
    final pick = options[_random.nextInt(options.length)];
    last = pick.kind;
    _streak = pick.kind == SegmentKind.rest || pick.kind == SegmentKind.pantry
        ? 0
        : _streak + 1;
    return pick;
  }
}
