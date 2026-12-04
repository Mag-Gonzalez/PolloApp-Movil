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
    this.overhead = false,
    this.active = .55,
    this.phase = 0,
  });

  final double x;
  final double width;
  final double height;
  final double period;
  final double warning;
  final bool overhead;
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
    this.flyer,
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
    this.cages = const [],
    this.switchPad,
  });

  static const width = 384.0;
  static const floor = 183.0;
  static const full = Rect.fromLTWH(0, floor, width, 33);

  final SegmentKind kind;
  final List<Rect> ground;
  final List<Rect> ledges;
  final List<CourseEnemy> enemies;
  final CourseEnemy? flyer;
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
  final List<double> cages;
  final Rect? switchPad;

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

  static const levelOneBossIndex = 8;
  static const levelOne = <SegmentPlan>[
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 190, 33), Rect.fromLTWH(254, floor, 130, 33)],
      ledges: [Rect.fromLTWH(270, 153, 70, 12)],
      enemies: [(left: 288, right: 318, floor: 153, pickle: true)],
      boxes: [(x: 70, y: 110, floor: floor, power: 0)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(300, 126, 14, 14))],
      sectionTitle: 'ENTRADA AL VALLE',
      routeLabel: 'Salta el hueco y sube a la repisa',
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [Rect.fromLTWH(0, floor, 60, 33), Rect.fromLTWH(324, floor, 60, 33)],
      ledges: [
        Rect.fromLTWH(52, 153, 50, 10),
        Rect.fromLTWH(108, 129, 50, 10),
        Rect.fromLTWH(164, 105, 106, 10),
        Rect.fromLTWH(276, 153, 50, 10),
      ],
      enemies: [
        (left: 180, right: 205, floor: 105, pickle: true),
        (left: 292, right: 316, floor: 153, pickle: false),
      ],
      boxes: [(x: 235, y: 42, floor: 105, power: 0)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(120, 104, 14, 14))],
      sectionTitle: 'LA ESCALADA DE PAN',
      routeLabel: 'Sube los escalones; el vacío no perdona',
    ),
    SegmentPlan(
      SegmentKind.rest,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(92, 153, 64, 12),
        Rect.fromLTWH(180, 129, 64, 12),
        Rect.fromLTWH(268, 153, 64, 12),
      ],
      enemies: [(left: 285, right: 315, floor: 153, pickle: false)],
      boxes: [(x: 118, y: 90, floor: 153, power: 0)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(210, 105, 14, 14), heart: true)],
      routeLabel: 'Descansa y recupera el aliento',
    ),
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 90, 33), Rect.fromLTWH(300, floor, 84, 33)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(92, 160, 48, 8),
          Offset(60, 0),
          period: 4.0,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(204, 150, 48, 8),
          Offset(0, -28),
          period: 3.6,
          phase: 1.0,
        ),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(90, floor, 210, 33))],
      enemies: [(left: 330, right: 360, floor: floor, pickle: true)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(220, 100, 14, 14))],
      sectionTitle: 'EL PUENTE DE LONCHERAS',
      routeLabel: 'Espera la lonchera y salta a la siguiente',
    ),
    SegmentPlan(
      SegmentKind.pantry,
      [Rect.fromLTWH(0, floor, 384, 33)],
      tunnelRoofs: [Rect.fromLTWH(96, 108, 190, 42)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(180, 158, 14, 14))],
      boxes: [(x: 50, y: 110, floor: floor, power: 0)],
      sectionTitle: 'EL TÚNEL DE MIGA',
      routeLabel: 'Agáchate y cruza sin levantarte',
    ),
    SegmentPlan(
      SegmentKind.patrol,
      [Rect.fromLTWH(0, floor, 384, 33)],
      enemies: [(left: 150, right: 180, floor: floor, pickle: true)],
      boxes: [(x: 210, y: 110, floor: floor, power: 1)],
      cannons: [
        CourseCannonPlan(
          x: 310,
          laneY: 152,
          direction: -1,
          interval: 2.6,
          speed: 150,
          range: 250,
        ),
      ],
      pickups: [CoursePickupPlan(Rect.fromLTWH(70, 118, 14, 14))],
      routeLabel: 'La salsa vuela a la altura del pecho: agáchate',
    ),
    SegmentPlan(
      SegmentKind.gauntlet,
      [Rect.fromLTWH(0, floor, 150, 33), Rect.fromLTWH(214, floor, 170, 33)],
      ledges: [Rect.fromLTWH(250, 153, 70, 12)],
      enemies: [(left: 280, right: 310, floor: 153, pickle: true)],
      boxes: [(x: 50, y: 110, floor: floor, power: 0)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(270, 120, 14, 14), heart: true)],
      sectionTitle: 'EL PASO DE LOS CHILES',
      routeLabel: 'Despeja el paso y salta el foso',
    ),
    SegmentPlan(
      SegmentKind.rest,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [Rect.fromLTWH(140, 153, 90, 12)],
      boxes: [(x: 40, y: 110, floor: floor, power: 0)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(180, 124, 14, 14), heart: true)],
      sectionTitle: 'ANTESALA DEL REY',
      routeLabel: 'Recupera fuerzas: el Rey aguarda al cruzar',
    ),
  ];

  static const valleyArena = SegmentPlan(
    SegmentKind.ridge,
    [full],
    ledges: [
      Rect.fromLTWH(69, 154, 49, 9),
      Rect.fromLTWH(137, 132, 49, 9),
      Rect.fromLTWH(190, 111, 39, 9),
      Rect.fromLTWH(273, 132, 49, 9),
    ],
    dynamicBossPlatforms: true,
    routeLabel: 'Rey Hamburguesa: salta las ondas y pisa desde arriba',
  );

  static const chapterExitValley = SegmentPlan(
    SegmentKind.rest,
    [full],
    sectionTitle: 'SALIDA DEL VALLE',
    routeLabel: 'Lleva el fragmento hasta la bandera',
  );

  // ── Capítulo II · Jardín carnívoro ──────────────────────────────────────
  // Ocho tramos artesanales y una arena. La dificultad crece desde las
  // emboscadas vegetales hasta el pantano y los túneles de raíces.
  static const forestBossIndex = 8;
  static const forest = <SegmentPlan>[
    SegmentPlan(
      SegmentKind.gap,
      [Rect.fromLTWH(0, floor, 150, 33), Rect.fromLTWH(214, floor, 170, 33)],
      ledges: [
        Rect.fromLTWH(110, 153, 50, 12),
        Rect.fromLTWH(250, 153, 70, 12),
      ],
      enemies: [(left: 300, right: 340, floor: floor, pickle: false)],
      shooters: [
        CourseShooterPlan(268, 153, enemy: FoodEnemy.carrot, interval: 2.5),
      ],
      risingTraps: [
        RisingTrapPlan(62, phase: 0),
        RisingTrapPlan(232, phase: 1.4),
      ],
      boxes: [(x: 120, y: 78, floor: 153, power: 0)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(300, 96, 14, 14))],
      flyer: (left: 310, right: 356, floor: 67, pickle: false),
      sectionTitle: 'JARDÍN DE LAS EMBOSCADAS',
      routeLabel: 'Lee las raíces y salta las emboscadas',
    ),
    SegmentPlan(
      SegmentKind.ridge,
      [Rect.fromLTWH(0, floor, 90, 33), Rect.fromLTWH(300, floor, 84, 33)],
      ledges: [
        Rect.fromLTWH(96, 159, 52, 12),
        Rect.fromLTWH(160, 135, 76, 12),
        Rect.fromLTWH(244, 159, 56, 12),
      ],
      enemies: [(left: 338, right: 366, floor: floor, pickle: true)],
      shooters: [
        CourseShooterPlan(285, 159, enemy: FoodEnemy.mushroom, interval: 3.1),
      ],
      risingTraps: [
        RisingTrapPlan(48, phase: .3),
        RisingTrapPlan(330, phase: 1.7),
      ],
      boxes: [(x: 180, y: 72, floor: 135, power: 1)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(211, 98, 14, 14), heart: true)],
      routeLabel: 'Sube por las enredaderas sin tocar el vacío',
    ),
    SegmentPlan(
      SegmentKind.patrol,
      [Rect.fromLTWH(0, floor, 130, 33), Rect.fromLTWH(176, floor, 208, 33)],
      ledges: [Rect.fromLTWH(80, 153, 56, 12), Rect.fromLTWH(236, 129, 80, 12)],
      enemies: [(left: 340, right: 370, floor: floor, pickle: false)],
      shooters: [
        CourseShooterPlan(290, 129, enemy: FoodEnemy.onion, interval: 2.4),
      ],
      risingTraps: [
        RisingTrapPlan(150, width: 26, phase: .2),
        RisingTrapPlan(60, phase: 1.5),
      ],
      boxes: [(x: 250, y: 66, floor: 129, power: 0)],
      pickups: [CoursePickupPlan(Rect.fromLTWH(275, 58, 14, 14))],
      sectionTitle: 'FLORES QUE DEVORAN',
      routeLabel: 'Espera la advertencia antes de cruzar',
    ),
    SegmentPlan(
      SegmentKind.loose,
      [Rect.fromLTWH(0, floor, 96, 33), Rect.fromLTWH(320, floor, 64, 33)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(100, 150, 48, 8),
          Offset(0, -30),
          period: 3.8,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(176, 148, 52, 8),
          Offset(40, 0),
          period: 4.4,
          phase: 1.1,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(270, 150, 48, 8),
          Offset(0, -26),
          period: 3.2,
          phase: .5,
        ),
      ],
      risingTraps: [
        RisingTrapPlan(150, width: 26, phase: .3),
        RisingTrapPlan(250, width: 26, phase: 1.5),
      ],
      shooters: [
        CourseShooterPlan(352, floor, enemy: FoodEnemy.mushroom, interval: 2.6),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(96, floor, 224, 33))],
      pickups: [CoursePickupPlan(Rect.fromLTWH(200, 92, 14, 14))],
      sectionTitle: 'PANTANO VENENOSO',
      routeLabel: 'Espera a las plataformas; el pantano quema',
    ),
    SegmentPlan(
      SegmentKind.loose,
      [Rect.fromLTWH(0, floor, 70, 33), Rect.fromLTWH(330, floor, 54, 33)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(76, 156, 48, 8),
          Offset(44, 0),
          period: 4.2,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(172, 150, 50, 8),
          Offset(36, -26),
          period: 4.0,
          phase: 1.3,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(270, 152, 48, 8),
          Offset(0, -26),
          period: 3.4,
          phase: .4,
        ),
      ],
      loose: Rect.fromLTWH(18, 120, 48, 9),
      risingTraps: [
        RisingTrapPlan(150, width: 26, phase: .4),
        RisingTrapPlan(260, width: 26, phase: 1.6),
      ],
      shooters: [
        CourseShooterPlan(354, floor, enemy: FoodEnemy.mushroom, interval: 2.8),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(70, floor, 260, 33))],
      pickups: [
        CoursePickupPlan(Rect.fromLTWH(212, 68, 14, 14)),
        CoursePickupPlan(Rect.fromLTWH(32, 62, 14, 14), heart: true),
      ],
      routeLabel: 'Calcula el vaivén y no mires abajo',
    ),
    SegmentPlan(
      SegmentKind.loose,
      [Rect.fromLTWH(0, floor, 80, 33), Rect.fromLTWH(288, floor, 96, 33)],
      movingPlatforms: [
        MovingPlatformPlan(
          Rect.fromLTWH(86, 150, 50, 8),
          Offset(0, -40),
          period: 4.0,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(168, 150, 54, 8),
          Offset(48, 0),
          period: 4.4,
          phase: 1.4,
        ),
        MovingPlatformPlan(
          Rect.fromLTWH(276, 156, 46, 8),
          Offset(0, -30),
          period: 3.2,
          phase: .8,
        ),
      ],
      risingTraps: [
        RisingTrapPlan(130, width: 26, height: 31, phase: .2),
        RisingTrapPlan(240, width: 26, height: 30, phase: 1.3),
      ],
      hazardVolumes: [HazardVolumePlan(Rect.fromLTWH(80, floor, 208, 33))],
      pickups: [CoursePickupPlan(Rect.fromLTWH(216, 111, 14, 14), heart: true)],
      sectionTitle: 'EL ABRAZO DEL PANTANO',
      routeLabel: 'No hay suelo continuo: salta con ritmo',
    ),
    SegmentPlan(
      SegmentKind.pantry,
      [Rect.fromLTWH(0, floor, 384, 33)],
      tunnelRoofs: [
        Rect.fromLTWH(36, 108, 120, 42),
        Rect.fromLTWH(210, 108, 130, 42),
      ],
      cannons: [
        CourseCannonPlan(
          x: 350,
          laneY: 152,
          direction: -1,
          interval: 2.4,
          speed: 150,
          range: 300,
        ),
      ],
      pickups: [
        CoursePickupPlan(Rect.fromLTWH(90, 158, 14, 14)),
        CoursePickupPlan(Rect.fromLTWH(260, 158, 14, 14), heart: true),
      ],
      sectionTitle: 'RAÍCES PROHIBIDAS',
      routeLabel: 'Agáchate: las raíces escupen proyectiles',
    ),
    SegmentPlan(
      SegmentKind.rest,
      [Rect.fromLTWH(0, floor, 384, 33)],
      ledges: [
        Rect.fromLTWH(100, 153, 80, 12),
        Rect.fromLTWH(230, 153, 80, 12),
      ],
      enemies: [(left: 300, right: 340, floor: floor, pickle: true)],
      shooters: [
        CourseShooterPlan(130, 153, enemy: FoodEnemy.carrot, interval: 2.6),
      ],
      risingTraps: [RisingTrapPlan(200, phase: .6)],
      boxes: [(x: 40, y: 110, floor: floor, power: 2)],
      pickups: [
        CoursePickupPlan(Rect.fromLTWH(270, 124, 14, 14), heart: true),
        CoursePickupPlan(Rect.fromLTWH(330, 124, 14, 14)),
      ],
      sectionTitle: 'ZONA DE RECUPERACIÓN',
      routeLabel: 'Recupera fuerzas: el Guardián Vegetal despierta',
    ),
  ];

  static const forestArena = SegmentPlan(
    SegmentKind.ridge,
    [full],
    ledges: [
      Rect.fromLTWH(58, 154, 50, 9),
      Rect.fromLTWH(138, 132, 54, 9),
      Rect.fromLTWH(102, 100, 32, 9),
      Rect.fromLTWH(284, 140, 54, 9),
    ],
    pickups: [CoursePickupPlan(Rect.fromLTWH(40, 120, 14, 14), heart: true)],
    routeLabel: 'Guardián Vegetal: raíces y semillas',
  );

  static const chapterExitForest = SegmentPlan(
    SegmentKind.rest,
    [full],
    pickups: [
      CoursePickupPlan(Rect.fromLTWH(86, 158, 14, 14), heart: true),
      CoursePickupPlan(Rect.fromLTWH(147, 158, 14, 14)),
    ],
    sectionTitle: 'SALIDA DEL JARDÍN',
    routeLabel: 'Lleva el segundo fragmento hasta la bandera',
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
