import 'dart:math' as math;
import 'dart:ui';

enum AdventureWorld {
  valley(
    'Valle de hamburguesas',
    'Rey Hamburguesa',
    Color(0xffffbd67),
    BossAttack.wave,
  ),
  forest(
    'Jardín de plantas carnívoras',
    'Guardián Vegetal',
    Color(0xffa9e6a1),
    BossAttack.roots,
  ),
  volcano(
    'Océano de salsa',
    'Don Picante',
    Color(0xffff8970),
    BossAttack.embers,
  ),
  ice(
    'Montaña congelada',
    'Helado Colosal',
    Color(0xffa8e4ff),
    BossAttack.icicles,
  ),
  factory(
    'Fábrica gastronómica',
    'Chef Mecánico',
    Color(0xffe4b985),
    BossAttack.sweep,
  ),
  night(
    'Fortaleza nocturna',
    'Aceituna Oscura',
    Color(0xffb7a3ef),
    BossAttack.dive,
  );

  const AdventureWorld(this.label, this.bossName, this.tint, this.attack);
  final String label;
  final String bossName;
  final Color tint;
  final BossAttack attack;
}

enum PuzzleKind {
  switchDoor('Golpea el interruptor'),
  keyDoor('Salta por la llave'),
  pressure('Empuja la caja a la placa'),
  sequence('Golpea 1, 2 y 3'),
  timed('Golpea y sube antes de que se apague'),
  secret('Golpea la grieta desde abajo');

  const PuzzleKind(this.clue);
  final String clue;
}

enum PuzzlePrize { power, life, secret }

enum BossAttack { wave, roots, embers, icicles, sweep, dive }

enum BossPhase { waiting, intro, warning, attack, exposed, hurt, defeated }

const adventureFloor = 183.0;

class SegmentPuzzle {
  SegmentPuzzle(this.kind, this.start, {this.switchPad}) : crateX = start + 109;

  final Rect? switchPad;

  final PuzzleKind kind;
  final double start;
  bool opened = false;
  bool claimed = false;
  int sequenceStep = 0;
  double crateX;
  double timer = 0;
  double errorTime = 0;

  bool get required => kind.index <= PuzzleKind.sequence.index;
  Rect get door => Rect.fromLTWH(start + 258, -200, 12, 383);
  Rect get crate => Rect.fromLTWH(crateX, 166, 17, 17);
  Rect get plate => Rect.fromLTWH(start + 188, 180, 25, 3);
  Rect get key => Rect.fromLTWH(start + 154, 99, 14, 12);
  Rect get timedLedge => Rect.fromLTWH(start + 157, 129, 82, 9);
  Rect get reward => Rect.fromLTWH(
    start + (kind == PuzzleKind.timed ? 208 : 180),
    kind == PuzzleKind.timed ? 64 : 135,
    15,
    15,
  );

  List<Rect> get pads => switch (kind) {
    PuzzleKind.switchDoor || PuzzleKind.timed => [
      switchPad?.shift(Offset(start, 0)) ??
          Rect.fromLTWH(start + 84, 108, 20, 18),
    ],
    PuzzleKind.sequence => [
      Rect.fromLTWH(start + 76, 108, 20, 18),
      Rect.fromLTWH(start + 131, 108, 20, 18),
      Rect.fromLTWH(start + 186, 108, 20, 18),
    ],
    PuzzleKind.secret when !opened => [Rect.fromLTWH(start + 167, 105, 46, 19)],
    _ => const [],
  };

  static const order = [2, 1, 3];

  Iterable<Rect> get solids sync* {
    if (required && !opened) yield door;
    if (kind == PuzzleKind.pressure) yield crate;
    if (kind == PuzzleKind.keyDoor) {
      yield Rect.fromLTWH(start + 135, 149, 55, 11);
    }
    if (timer > 0 && kind == PuzzleKind.timed) yield timedLedge;
    yield* pads;
  }

  void push(Rect player, double dx) {
    if (kind != PuzzleKind.pressure ||
        opened ||
        player.bottom <= crate.top ||
        player.top >= crate.bottom) {
      return;
    }
    if (dx > 0 &&
        player.right <= crate.left + .001 &&
        player.right + dx > crate.left) {
      crateX = math.min(
        plate.center.dx - crate.width / 2,
        crateX + player.right + dx - crate.left,
      );
    } else if (dx < 0 &&
        player.left >= crate.right - .001 &&
        player.left + dx < crate.right) {
      crateX = math.max(start + 65, crateX + player.left + dx - crate.right);
    }
    if (plate.left <= crate.center.dx && crate.center.dx <= plate.right) {
      opened = true;
    }
  }

  void bump(Rect pad, Rect player) {
    final index = pads.indexOf(pad);
    if (index < 0) return;
    switch (kind) {
      case PuzzleKind.switchDoor:
      case PuzzleKind.secret:
        opened = true;
      case PuzzleKind.timed:
        if (!player.overlaps(timedLedge)) timer = 5;
      case PuzzleKind.sequence:
        if (opened) return;
        final digit = order[index];
        if (digit == sequenceStep + 1) {
          sequenceStep++;
          opened = sequenceStep == order.length;
        } else {
          sequenceStep = digit == 1 ? 1 : 0;
          errorTime = .65;
        }
      default:
        break;
    }
  }

  PuzzlePrize? update(Rect player, double dt) {
    timer = math.max(0, timer - dt);
    errorTime = math.max(0, errorTime - dt);
    if (kind == PuzzleKind.keyDoor && player.overlaps(key)) opened = true;
    if (!required &&
        !claimed &&
        (opened || timer > 0) &&
        player.overlaps(reward)) {
      claimed = true;
      return kind == PuzzleKind.timed ? PuzzlePrize.life : PuzzlePrize.secret;
    }
    if (required && opened && !claimed && player.center.dx > door.right + 12) {
      claimed = true;
      return PuzzlePrize.power;
    }
    return null;
  }

  void resetAttempt() {
    if (opened) return;
    crateX = start + 109;
    sequenceStep = 0;
    errorTime = timer = 0;
  }
}

class ArenaBoss {
  ArenaBoss(this.world, this.start, this.level, {this.isChef = false})
    : maxHealth = 3 + math.min(2, (level - 1) ~/ 6),
      health = 3 + math.min(2, (level - 1) ~/ 6);

  final AdventureWorld world;
  final double start;
  final int level;
  static const chefLeftLedge = Rect.fromLTWH(119, 129, 38, 9);
  static const chefRightLedge = Rect.fromLTWH(302, 137, 42, 9);

  final bool isChef;
  String get chefStage => switch (health) {
    3 => 'EL CHEF FURIOSO',
    2 => 'LA RECETA DEL CAOS',
    _ => 'LA COCINA COLAPSA',
  };
  String get name => isChef ? 'Chef del Caos' : world.bossName;
  final int maxHealth;
  int health;
  BossPhase phase = BossPhase.waiting;
  double elapsed = 0;
  double targetX = 0;
  int _turn = 0;
  int _seedDirection = 1;
  double get center => start + 248;
  double get checkpoint => start + 39;
  double get bodyX {
    if (!isChef || health != 3 || phase != BossPhase.attack) return center;
    final travel = (attackProgress / .72).clamp(0.0, 1.0);
    final reach = _seedDirection < 0 ? 204 : 77;
    return center + _seedDirection * reach * (1 - (2 * travel - 1).abs());
  }

  Rect get body {
    final x = bodyX.roundToDouble();
    if (isChef) {
      // The hat and outstretched hands extend beyond the head and torso.
      final top = phase == BossPhase.warning ? 144.0 : 146.0;
      return Rect.fromLTRB(x - 18, top, x + 19, 183);
    }
    if (isValleyLevelOne || isForest) {
      // The atlas places the crown and leaves above the main silhouette.
      final lift = switch (phase) {
        BossPhase.warning || BossPhase.hurt => 4.0,
        BossPhase.exposed => 6.0,
        _ => 2.0,
      };
      return Rect.fromLTRB(
        x - (isForest ? 18 : 20),
        139 + (isForest ? 10 : 8) + lift,
        x + 20,
        183,
      );
    }
    return Rect.fromLTWH(x - 18, 148, 36, 35);
  }

  Rect get entry => Rect.fromLTWH(start + 8, -200, 10, 383);
  Rect get exit => Rect.fromLTWH(start + 350, -200, 12, 383);
  bool get cleared => phase == BossPhase.defeated;
  bool get active => phase != BossPhase.waiting && !cleared;
  bool get isValleyLevelOne => world == AdventureWorld.valley && level == 1;
  bool get isForest => world == AdventureWorld.forest;

  /// El Guardián Vegetal alterna raíces (saltar) y semillas (agacharse).
  bool get _forestSeedTurn => isForest && _turn.isEven;
  bool get _forestCombo => isForest && !_forestSeedTurn && health == 1;

  /// Semillas a la altura del pecho: el jugador debe agacharse.
  bool get forestSeedAttack =>
      _forestSeedTurn &&
      (phase == BossPhase.warning || phase == BossPhase.attack);

  BossAttack get pattern => level > 6 && _turn.isEven
      ? BossAttack.values[(world.attack.index + 2) % BossAttack.values.length]
      : world.attack;

  double get warningTime => isChef
      ? 1.2
      : isValleyLevelOne
      ? 1.15
      : isForest
      ? .92
      : .83 - math.min(.19, ((level - 1) ~/ 6) * .045);
  double get attackTime => isChef
      ? (health == 3 ? 6 : 8)
      : switch (pattern) {
          BossAttack.wave => isValleyLevelOne ? 2.2 : 1.15,
          BossAttack.roots => isForest ? 1.15 : .78,
          BossAttack.embers => 1.35,
          BossAttack.icicles => .90,
          BossAttack.sweep => 1.15,
          BossAttack.dive => 1.13,
        };
  double get exposedTime => isChef
      ? 5
      : isValleyLevelOne
      ? 7.2
      : isForest
      ? 2.7
      : 2.45;
  double get attackProgress => (elapsed / attackTime).clamp(0.0, 1.0);

  Rect? get _warningPlatform {
    if (isChef) {
      if (health != 1 ||
          phase != BossPhase.warning && phase != BossPhase.attack) {
        return null;
      }
      return (_seedDirection < 0 ? chefLeftLedge : chefRightLedge).shift(
        Offset(start, 0),
      );
    }
    if (!isValleyLevelOne ||
        phase != BossPhase.warning && phase != BossPhase.attack) {
      return null;
    }
    const platforms = [
      Rect.fromLTWH(69, 154, 49, 9),
      Rect.fromLTWH(137, 132, 49, 9),
      Rect.fromLTWH(190, 111, 39, 9),
      Rect.fromLTWH(273, 132, 49, 9),
    ];
    return platforms[_turn % platforms.length].shift(Offset(start, 0));
  }

  bool willCollapse(Rect platform) => _warningPlatform == platform;
  bool isCollapsing(Rect platform) =>
      phase == BossPhase.attack && _warningPlatform == platform;

  String get instruction => isChef
      ? switch (health) {
          3 => 'Salta la embestida y las ondas',
          2 => 'Agáchate ante las ráfagas',
          _ => 'Evita el fuego y las ráfagas',
        }
      : switch (pattern) {
          BossAttack.wave => 'Salta la onda',
          BossAttack.roots =>
            isForest
                ? (_forestSeedTurn
                      ? 'Agáchate ante las semillas'
                      : _forestCombo
                      ? 'Salta las raíces y esquiva la semilla'
                      : 'Salta las raíces')
                : 'Sal de las raíces',
          BossAttack.embers => 'Esquiva las brasas',
          BossAttack.icicles => 'Evita las columnas',
          BossAttack.sweep => 'Salta el barrido',
          BossAttack.dive => 'Esquiva la embestida',
        };

  Iterable<Rect> get solids sync* {
    if (!cleared) yield exit;
    if (active) yield entry;
  }

  Iterable<Rect> get warnings sync* {
    if (phase != BossPhase.warning) return;
    if (isChef) {
      if (health == 3) {
        yield Rect.fromLTWH(start + 27, 177, 304, 5);
      } else {
        yield Rect.fromLTWH(start + 26, 149, 315, 10);
        if (health == 1) {
          for (final x in _chefVents) {
            yield Rect.fromLTWH(x - 14, 175, 28, 7);
          }
        }
      }
      return;
    }
    if (isForest) {
      if (_forestSeedTurn) {
        // Franja a la altura del pecho: hay que agacharse.
        yield Rect.fromLTWH(start + 26, 149, 332, 10);
      } else {
        yield Rect.fromLTWH(targetX - 17, 177, 34, 4);
        if (_forestCombo) {
          yield Rect.fromLTWH(start + 26, 149, 332, 10);
          final twin = (targetX + _seedDirection * 96).clamp(
            start + 50,
            start + 320,
          );
          yield Rect.fromLTWH(twin - 17, 177, 34, 4);
        }
      }
      return;
    }
    switch (pattern) {
      case BossAttack.wave || BossAttack.sweep || BossAttack.dive:
        yield Rect.fromLTWH(start + 28, 178, 301, 3);
      case BossAttack.roots:
        yield Rect.fromLTWH(targetX - 17, 177, 34, 4);
      case BossAttack.embers:
        yield Rect.fromLTWH(center - 65, 178, 129, 3);
      case BossAttack.icicles:
        yield Rect.fromLTWH(targetX - 10, 70, 20, 111);
        yield Rect.fromLTWH(targetX - 57, 70, 18, 111);
    }
  }

  Iterable<Rect> get hazards sync* {
    if (phase != BossPhase.attack) return;
    final t = attackProgress;
    if (isChef) {
      yield* _chefHazards();
      return;
    }
    if (isForest) {
      if (_forestSeedTurn) {
        final travel = 184 * t;
        yield Rect.fromLTWH(center + _seedDirection * travel - 7, 149, 14, 10);
        if (health <= 1) {
          yield Rect.fromLTWH(
            center - _seedDirection * travel - 7,
            149,
            14,
            10,
          );
        }
      } else {
        if (t < .73) yield Rect.fromLTWH(targetX - 14, 155, 28, 28);
        if (_forestCombo && t >= .68) {
          final travel = 180 * (t - .68) / .32;
          yield Rect.fromLTWH(
            center + _seedDirection * travel - 7,
            149,
            14,
            10,
          );
        }
        if (_forestCombo && t < .73) {
          final twin = (targetX + _seedDirection * 96).clamp(
            start + 50,
            start + 320,
          );
          yield Rect.fromLTWH(twin - 14, 155, 28, 28);
        }
      }
      return;
    }
    switch (pattern) {
      case BossAttack.wave:
        if (isValleyLevelOne) {
          yield Rect.fromLTWH(center - 40 - 180 * t, 172, 20, 11);
          yield Rect.fromLTWH(center + 20 + 180 * t, 172, 20, 11);
        } else {
          yield Rect.fromLTWH(center - 214 * t, 172, 20, 11);
        }
      case BossAttack.roots:
        if (t < .73) yield Rect.fromLTWH(targetX - 14, 155, 28, 28);
      case BossAttack.embers:
        for (final direction in [-1, 1]) {
          yield Rect.fromLTWH(
            center + direction * 142 * t - 6,
            169 - 33 * math.sin(t * math.pi),
            12,
            14,
          );
        }
      case BossAttack.icicles:
        yield Rect.fromLTWH(targetX - 8, 62 + 112 * t, 16, 15);
        if (t > .22) yield Rect.fromLTWH(targetX - 54, 48 + 133 * t, 15, 16);
      case BossAttack.sweep:
        yield Rect.fromLTWH(start + 30 + 247 * t, 167, 30, 16);
      case BossAttack.dive:
        yield Rect.fromLTWH(
          center - 201 * t,
          159 - 29 * math.sin(t * math.pi),
          30,
          19,
        );
    }
  }

  Iterable<double> get _chefVents => [
    targetX,
    (targetX + (targetX < center ? 90 : -90)).clamp(start + 42, start + 327),
  ];

  Iterable<Rect> _chefHazards() sync* {
    if (health == 3) {
      for (final launch in [.0, 3.45, 5.05]) {
        final age = elapsed - launch;
        if (age < 0 || age > 1.8) continue;
        for (final direction in [-1, 1]) {
          final x = center + direction * (22 + age * 141);
          if (x > start + 22 && x < start + 344) {
            yield Rect.fromLTWH(x - 9, 172, 18, 11);
          }
        }
      }
      return;
    }
    if (health == 1 &&
        (elapsed < .85 ||
            elapsed >= 2.5 && elapsed < 3.35 ||
            elapsed >= 5.2 && elapsed < 6.05)) {
      for (final x in _chefVents) {
        yield Rect.fromLTWH(x - 14, 151, 28, 32);
      }
    }
    final launches = health == 2
        ? [.0, 1.35, 2.7, 4.05, 5.4, 6.65]
        : [1.1, 3.6, 4.65, 6.25];
    for (final launch in launches) {
      final age = elapsed - launch;
      if (age < 0 || age > 2) continue;
      for (final direction in [-1, 1]) {
        final x = center + direction * (18 + age * 149);
        if (x > start + 22 && x < start + 344) {
          yield Rect.fromLTWH(x - 7, 149, 14, 9);
        }
      }
    }
  }

  void update(double dt, Rect player) {
    elapsed += dt;
    switch (phase) {
      case BossPhase.waiting:
        if (player.center.dx >= start + 52 && player.left < center) {
          _enter(BossPhase.intro);
        }
      case BossPhase.intro:
        if (elapsed >= 1) _telegraph(player);
      case BossPhase.warning:
        if (elapsed >= warningTime) _enter(BossPhase.attack);
      case BossPhase.attack:
        if (elapsed >= attackTime) _enter(BossPhase.exposed);
      case BossPhase.exposed:
        if (elapsed >= exposedTime) _telegraph(player);
      case BossPhase.hurt:
        if (elapsed >= .62) _telegraph(player);
      case BossPhase.defeated:
        break;
    }
  }

  bool landsOnBody(Rect player, double previousBottom, bool descending) =>
      descending && previousBottom <= body.top + 2 && player.overlaps(body);

  bool stomp(Rect player, double previousBottom, bool descending) {
    if (phase != BossPhase.exposed ||
        !landsOnBody(player, previousBottom, descending)) {
      return false;
    }
    health--;
    _enter(health == 0 ? BossPhase.defeated : BossPhase.hurt);
    return true;
  }

  void resetAttempt() {
    if (cleared) return;
    health = maxHealth;
    _turn = 0;
    _enter(BossPhase.waiting);
  }

  void _telegraph(Rect player) {
    _turn++;
    targetX = player.center.dx.clamp(start + 50, start + 320);
    _seedDirection = player.center.dx >= center ? 1 : -1;
    _enter(BossPhase.warning);
  }

  void _enter(BossPhase next) {
    phase = next;
    elapsed = 0;
  }
}

enum FoodMotion { walk, hop, flutter, charge }

enum FoodEnemy {
  tomato(FoodMotion.hop),
  nugget(FoodMotion.walk),
  burger(FoodMotion.charge),
  onion(FoodMotion.walk),
  mushroom(FoodMotion.hop),
  carrot(FoodMotion.charge),
  chili(FoodMotion.walk),
  pepper(FoodMotion.charge),
  drop(FoodMotion.hop),
  ice(FoodMotion.charge),
  iceCream(FoodMotion.hop),
  robot(FoodMotion.walk),
  toaster(FoodMotion.hop),
  fork(FoodMotion.charge),
  olive(FoodMotion.flutter),
  bat(FoodMotion.flutter);

  const FoodEnemy(this.motion);
  final FoodMotion motion;

  static const byWorld = [
    [tomato, nugget, burger],
    [onion, mushroom, carrot],
    [chili, pepper, drop],
    [ice, iceCream],
    [robot, toaster, fork],
    [olive, bat],
  ];
}
