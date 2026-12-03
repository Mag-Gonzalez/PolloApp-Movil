import 'dart:math' as math;
import 'dart:ui';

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

enum SegmentKind { rest, steps, pantry, patrol, gap, ridge, loose, gauntlet }

class SegmentPlan {
  const SegmentPlan(
    this.kind,
    this.ground, {
    this.ledges = const [],
    this.enemies = const [],
    this.boxes = const [],
    this.loose,
  });

  static const width = 384.0;
  static const floor = 183.0;
  static const full = Rect.fromLTWH(0, floor, width, 33);

  final SegmentKind kind;
  final List<Rect> ground;
  final List<Rect> ledges;
  final List<CourseEnemy> enemies;
  final List<CourseBox> boxes;
  final Rect? loose;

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
