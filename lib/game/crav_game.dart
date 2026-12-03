import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'adventure.dart';
import 'adventure_art.dart';
import 'character_animation.dart';
import 'distance_record.dart';
import 'endless_course.dart';
import 'pixel_art.dart';
import 'world_art.dart';

typedef GameHud = ({int score, int sauces, int lives});
typedef RunStats = ({
  int meters,
  int record,
  int difficulty,
  CourseTheme theme,
  bool newRecord,
});

enum PowerUp {
  hot('TURBO', Color(0xffff7258), 8),
  mustard('SALTO', Color(0xffffdb6c), 8),
  legendary('ESCUDO', Color(0xffa7f0cd), 10);

  const PowerUp(this.label, this.color, this.duration);
  final String label;
  final Color color;
  final double duration;
}

class CravGame extends FlameGame {
  CravGame({int? seed}) : _seeds = math.Random(seed) {
    _generator = CourseGenerator(_seeds.nextInt(1 << 31));
    _puzzleOffset = _seeds.nextInt(4);
  }

  static const sceneWidth = 384.0;
  static const sceneHeight = 216.0;
  static const startingLives = 3;
  static const _startX = 27.0;
  static const _openingWidth = 1168.0;
  static const _pixelsPerMeter = 4.0;
  static const _stageLength = 7;
  static const _levelOneBossIndex = SegmentPlan.levelOneBossIndex;
  static const _endlessStartIndex = _levelOneBossIndex + 1;
  static const _retreat = SegmentPlan.width * 2;
  static const _floor = 183.0;
  static const _tile = 18.0;
  static const _playerWidth = PlayerKinematics.width;
  static const _standingPlayerHeight = PlayerKinematics.height;
  static const _burger = Rect.fromLTWH(182, 130, 86, 53);

  static const _firstCheckpoint = 805.0;
  static const _openingGate = 1151.0;
  static const _fixedStep = PlayerKinematics.step;
  static const _boost = Rect.fromLTWH(954, 143, 19, 2);
  static const _secret = Rect.fromLTWH(553, 61, 12, 18);

  final hud = ValueNotifier<GameHud>((
    score: 0,
    sauces: 0,
    lives: startingLives,
  ));
  final run = ValueNotifier<RunStats>((
    meters: 0,
    record: 0,
    difficulty: 1,
    theme: CourseTheme.golden,
    newRecord: false,
  ));
  final math.Random _seeds;
  final _recordStore = const DistanceRecord();
  int _record = 0;
  int _recordAtStart = 0;
  int _submittedRecord = 0;
  double _furthest = _startX;
  double _checkpoint = _startX;
  late CourseGenerator _generator;
  late int _puzzleOffset;
  ArenaBoss? _pendingArena;
  int _adventureLevel = 1;
  final _chunks = <_CourseChunk>[];
  int _nextChunk = 0;
  SegmentKind? _firstPattern;
  double _leftLimit = 0;

  final showResult = ValueNotifier(false);
  final progress = ValueNotifier(0);
  final playerPaused = ValueNotifier(false);
  final activePower = ValueNotifier<({PowerUp power, int seconds})?>(null);
  final keys = <LogicalKeyboardKey>{};
  bool left = false;
  bool right = false;
  bool crouch = false;
  bool reducedMotion = false;
  bool _jumpHeld = false;
  double _jumpBuffer = 0;

  final _openingPlatforms = const [
    Rect.fromLTWH(0, _floor, _openingWidth, 33),
    _burger,
    Rect.fromLTWH(341, 132, 54, 15),
    Rect.fromLTWH(470, 130, 86, 32),
    Rect.fromLTWH(625, 118, 58, 15),
    Rect.fromLTWH(743, 154, 45, 29),
    Rect.fromLTWH(538, 79, 40, 10),
    Rect.fromLTWH(848, 159, 29, 24),
    Rect.fromLTWH(930, 143, 55, 40),
    Rect.fromLTWH(1002, 106, 72, 77),
  ];
  final _openingBlocks = [
    for (final x in [65.0, 85.0, 705.0])
      _SauceBlock(Rect.fromLTWH(x, 110, _tile, _tile), _floor),
    _SauceBlock(const Rect.fromLTWH(209, 62, _tile, _tile), _burger.top),
    _SauceBlock(
      const Rect.fromLTWH(431, 110, _tile, _tile),
      _floor,
      PowerUp.hot,
    ),
    _SauceBlock(
      const Rect.fromLTWH(591, 110, _tile, _tile),
      _floor,
      PowerUp.mustard,
    ),
  ];

  /// Ladrillos decorativos que también son sólidos, como en la referencia.
  final _bricks = const [
    Rect.fromLTWH(47, 110, _tile, _tile),
    Rect.fromLTWH(189, 62, _tile, _tile),
    Rect.fromLTWH(229, 62, _tile, _tile),
    Rect.fromLTWH(411, 110, _tile, _tile),
    Rect.fromLTWH(571, 110, _tile, _tile),
    Rect.fromLTWH(611, 110, _tile, _tile),
    Rect.fromLTWH(685, 110, _tile, _tile),
  ];

  /// Botellas, tarros y limones repartidos por el escenario.
  final _decor = const [
    _Decor('ketchup', 75, 162),
    _Decor('mustard', 85, 162),
    _Decor('lemon', 160, 173),
    _Decor('jar', 232, 51),
    _Decor('ketchup', 350, 111),
    _Decor('mustard', 360, 111),
    _Decor('ketchup', 448, 162),
    _Decor('mustard', 456, 162),
    _Decor('lemon', 300, 173),
    _Decor('jar', 630, 107),
    _Decor('ketchup', 640, 97),
    _Decor('mustard', 650, 97),
    _Decor('ketchup', 755, 133),
    _Decor('mustard', 765, 133),
    _Decor('ketchup', 820, 162),
    _Decor('mustard', 832, 162),
  ];

  final _openingEnemies = [
    _Enemy(116, 144, _floor),
    _Enemy(276, 313, _floor),
    _Enemy(485, 530, 130),
    _Enemy(824, 829, _floor, pickle: true),
    _Enemy(1014, 1048, 106, pickle: true),
  ];

  late final WorldArt _worldArt;
  late final AdventureArt _adventureArt;
  late final Picture _terrain;
  double _worldTime = 0;
  late final Image _characters;
  final _chicken = CharacterAnimation(CharacterClip.idle);
  final _pixelPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  double _x = _startX;
  double _y = _floor - _standingPlayerHeight;
  double _vy = 0;
  double _vx = 0;
  double _accumulator = 0;
  double _coyote = 0;
  double _cameraX = 0;
  double _cameraY = 0;
  double _powerTime = 0;
  PowerUp? _activePower;
  bool _variableJump = false;
  bool _secretFound = false;
  bool _boostLatched = false;
  bool _springLatched = false;
  double _immunity = 0;
  double _hurtTimer = 0;
  double _landTime = 0;
  bool _grounded = true;
  bool _isCrouched = false;
  bool _facingRight = true;

  Iterable<Rect> get _solids sync* {
    if (_leftLimit == 0) {
      yield* _openingPlatforms;
      yield* _bricks;
    }
    for (final chunk in _chunks) {
      yield* chunk.solids;
    }
    for (final block in _blocks) {
      yield block.rect;
    }
  }

  Iterable<_SauceBlock> get _blocks sync* {
    if (_leftLimit == 0) yield* _openingBlocks;
    for (final chunk in _chunks) {
      yield* chunk.blocks;
    }
  }

  Iterable<_Enemy> get _enemies sync* {
    if (_leftLimit == 0) yield* _openingEnemies;
    for (final chunk in _chunks) {
      yield* chunk.enemies;
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    images.prefix = 'assets/game/';
    final art = await images.loadAll([
      'parallax.png',
      'miga.png',
      'objetos.png',
    ]);
    _worldArt = WorldArt(art[0], art[1], art[2]);
    _terrain = _worldArt.bakeTerrain(_openingPlatforms, _burger, _bricks);
    _characters = await images.load('personajes.png');
    _adventureArt = AdventureArt(await images.load('aventura.png'));
    _record = await _recordStore.load();
    _recordAtStart = _submittedRecord = _record;
    _publishRun();
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) flushRecord();
    super.lifecycleStateChange(state);
  }

  @override
  void onRemove() {
    flushRecord();
    if (isLoaded) _terrain.dispose();
    for (final chunk in _chunks) {
      chunk.picture?.dispose();
      chunk.picture = null;
    }
    super.onRemove();
  }

  void jump() {
    if (playerPaused.value || hud.value.lives == 0) return;
    _jumpHeld = true;
    _jumpBuffer = .12;
  }

  void setCrouch(bool pressed) => crouch = pressed;

  void releaseJump() => _jumpHeld = false;

  void togglePause() {
    if (hud.value.lives == 0) return;
    clearInput();
    if (playerPaused.value) {
      resumeEngine();
    } else {
      pauseEngine();
    }
    playerPaused.value = !playerPaused.value;
  }

  void clearInput() {
    keys.clear();
    left = right = _jumpHeld = false;
    crouch = false;
    _jumpBuffer = 0;
  }

  void restart() {
    flushRecord();
    _recordAtStart = _record;
    _x = _furthest = _checkpoint = _startX;
    _leftLimit = 0;
    _nextChunk = 0;
    _pendingArena = null;
    _adventureLevel = 1;
    _puzzleOffset = (_puzzleOffset + 1 + _seeds.nextInt(3)) % 4;
    for (final chunk in _chunks) {
      chunk.picture?.dispose();
    }
    _chunks.clear();
    _generator = CourseGenerator(_seeds.nextInt(1 << 31))..last = _firstPattern;
    _worldTime = 0;
    _publishRun();
    progress.value = 0;
    if (playerPaused.value) {
      resumeEngine();
      playerPaused.value = false;
    }
    _isCrouched = false;
    _y = _floor - _playerHeight;
    _vx = _vy = _immunity = _hurtTimer = _landTime = 0;
    _accumulator = _coyote = _cameraX = _cameraY = _powerTime = 0;
    _variableJump = _secretFound = _boostLatched = _springLatched = false;
    _activePower = null;
    activePower.value = null;
    _grounded = _facingRight = true;
    _chicken.reset(CharacterClip.idle);
    showResult.value = false;
    clearInput();
    for (final block in _openingBlocks) {
      block.used = block.collected = false;
      block.rise = 0;
      block.pickupTime = null;
    }
    for (final pepper in _openingEnemies) {
      pepper.reset();
    }
    hud.value = (score: 0, sauces: 0, lives: startingLives);
  }

  @override
  void update(double dt) {
    if (playerPaused.value) return;
    super.update(dt);
    if (hud.value.lives == 0) {
      _chicken.update(CharacterClip.death, dt);
      for (final enemy in _enemies) {
        enemy.rest(dt);
      }
      if (reducedMotion || _chicken.elapsed >= CharacterClip.death.duration) {
        showResult.value = true;
      }
      return;
    }
    _syncChunks();
    _accumulator += math.min(dt, .15);
    while (_accumulator + 1e-10 >= _fixedStep && hud.value.lives > 0) {
      _accumulator -= _fixedStep;
      _step(_fixedStep);
    }
    _publishRun();
    if (_record >= _submittedRecord + 12 || hud.value.lives == 0) flushRecord();
  }

  void _publishRun() {
    final meters = ((_furthest - _startX) / _pixelsPerMeter).floor();
    _record = math.max(_record, meters);
    final climate = CourseClimate.at(meters.toDouble());
    run.value = (
      meters: meters,
      record: _record,
      difficulty: CourseGenerator.difficulty(meters),
      theme: climate.current,
      newRecord: meters > _recordAtStart,
    );
    progress.value = climate.progress;
  }

  void flushRecord() {
    if (_record <= _submittedRecord) return;
    _submittedRecord = _record;
    unawaited(_recordStore.save(_record));
  }

  void _syncChunks() {
    final ahead =
        math.max(_furthest, _cameraX + sceneWidth) + SegmentPlan.width * 2;
    while (_openingWidth + _nextChunk * SegmentPlan.width < ahead &&
        (_pendingArena?.cleared ?? true)) {
      final meters = ((_furthest - _startX) / _pixelsPerMeter).floor();
      final index = _nextChunk++;
      final inLevelOne = index < SegmentPlan.levelOne.length;
      final levelOneBoss = index == _levelOneBossIndex;
      final endlessIndex = index - _endlessStartIndex;
      final phase = inLevelOne
          ? index
          : levelOneBoss
          ? _stageLength - 1
          : endlessIndex % _stageLength;
      final level = index <= _levelOneBossIndex
          ? 1
          : 2 + endlessIndex ~/ _stageLength;
      final world =
          AdventureWorld.values[(level - 1) % AdventureWorld.values.length];
      final difficulty = inLevelOne ? 1 : CourseGenerator.difficulty(meters);
      final start = _openingWidth + index * SegmentPlan.width;
      final plan = inLevelOne
          ? SegmentPlan.levelOne[index]
          : levelOneBoss
          ? SegmentPlan.valleyArena
          : null;
      final puzzle = plan?.puzzleKind != null
          ? SegmentPuzzle(plan!.puzzleKind!, start)
          : switch (phase) {
              3 => SegmentPuzzle(
                PuzzleKind.values[(level - 1 + _puzzleOffset) % 4],
                start,
              ),
              4 => SegmentPuzzle(
                level.isOdd ? PuzzleKind.timed : PuzzleKind.secret,
                start,
              ),
              _ => null,
            };
      final boss = levelOneBoss || !inLevelOne && phase == 6
          ? ArenaBoss(world, start, level)
          : null;
      if (boss != null) _pendingArena = boss;
      var selectedPlan = plan;
      if (selectedPlan == null) {
        final previous = _generator.last;
        selectedPlan = phase <= 2
            ? _generator.next(difficulty + (phase == 2 ? 1 : 0))
            : SegmentPlan.catalog.first;
        if (phase == 1) selectedPlan = SegmentPlan.forWorld(world);
        if (phase == 2 && selectedPlan.enemies.isEmpty) {
          selectedPlan =
              SegmentPlan.catalog[previous == SegmentKind.patrol ? 5 : 3];
          _generator.last = selectedPlan.kind;
        }
      }
      if (index == 0) _firstPattern = selectedPlan.kind;
      _chunks.add(
        _CourseChunk(
          index,
          selectedPlan,
          difficulty,
          world,
          level: level,
          puzzle: puzzle,
          boss: boss,
          recovery: !inLevelOne && !levelOneBoss && phase == 5,
          time: _worldTime,
        ),
      );
    }
    final keepFrom = math.min(
      _checkpoint - SegmentPlan.width,
      _furthest - _retreat,
    );
    if (_leftLimit == 0 && keepFrom > _openingWidth && _chunks.isNotEmpty) {
      _leftLimit = _openingWidth;
    }
    while (_chunks.isNotEmpty && _chunks.first.end < keepFrom) {
      final retired = _chunks.removeAt(0);
      _leftLimit = retired.end;
      retired.picture?.dispose();
    }
  }

  double get _playerHeight =>
      _isCrouched ? PlayerKinematics.crouchedHeight : _standingPlayerHeight;

  Rect get _player => Rect.fromLTWH(_x, _y, _playerWidth, _playerHeight);

  @visibleForTesting
  Rect get debugPlayer => _player;
  @visibleForTesting
  CharacterClip get debugPlayerClip => _chicken.clip;
  @visibleForTesting
  bool get debugGrounded => _grounded;
  @visibleForTesting
  bool get debugCrouched => _isCrouched;
  @visibleForTesting
  Iterable<Rect> get debugPeppers =>
      _enemies.where((enemy) => !enemy.defeated).map((enemy) => enemy.hitbox);
  @visibleForTesting
  Offset get debugCamera => Offset(_cameraX, _cameraY);
  @visibleForTesting
  bool get debugCheckpoint => _checkpoint > _startX;
  @visibleForTesting
  double get debugRespawnX => _checkpoint;
  @visibleForTesting
  int get debugChunkCount => _chunks.length;
  @visibleForTesting
  int get debugAdventureLevel => _adventureLevel;
  @visibleForTesting
  ArenaBoss? get debugArena => _pendingArena;
  @visibleForTesting
  Iterable<SegmentPuzzle> get debugPuzzles =>
      _chunks.map((chunk) => chunk.puzzle).whereType<SegmentPuzzle>();
  @visibleForTesting
  Set<FoodEnemy> get debugFoodRoster =>
      _enemies.map((enemy) => enemy.food).whereType<FoodEnemy>().toSet();
  @visibleForTesting
  Iterable<SegmentKind> get debugChunkKinds =>
      _chunks.map((chunk) => chunk.plan.kind);
  @visibleForTesting
  Iterable<Rect> get debugProjectiles => [
    ..._enemies.expand((enemy) => enemy.projectiles.map((shot) => shot.rect)),
    ..._chunks.expand(
      (chunk) => chunk.cannons.expand(
        (cannon) => cannon.projectiles.map((shot) => shot.rect),
      ),
    ),
  ];
  @visibleForTesting
  Iterable<Rect> get debugMovingPlatforms => _chunks
      .expand((chunk) => chunk.movingPlatforms)
      .where((platform) => platform.active)
      .map((platform) => platform.rect);
  @visibleForTesting
  int get debugShooterCount =>
      _enemies.where((enemy) => enemy.shooter != null).length;
  @visibleForTesting
  int get debugRisingTrapCount =>
      _chunks.fold(0, (count, chunk) => count + chunk.risingTraps.length);
  @visibleForTesting
  int get debugCannonCount =>
      _chunks.fold(0, (count, chunk) => count + chunk.cannons.length);
  @visibleForTesting
  int get debugPickupCount =>
      _chunks.fold(0, (count, chunk) => count + chunk.pickups.length);
  @visibleForTesting
  List<String?> get debugSectionTitles =>
      _chunks.map((chunk) => chunk.plan.sectionTitle).toList();
  @visibleForTesting
  void debugPlaceOnMovingPlatform(int index) {
    final platforms = [for (final chunk in _chunks) ...chunk.movingPlatforms]
        .where((platform) => platform.active)
        .toList();
    if (index < 0 || index >= platforms.length) {
      throw RangeError.index(index, platforms);
    }
    final rect = platforms[index].rect;
    _x = rect.center.dx - _playerWidth / 2;
    _y = rect.top - _playerHeight;
    _vx = _vy = 0;
    _grounded = true;
  }

  @visibleForTesting
  Iterable<double> debugPitEdges({bool openOnly = false}) => _chunks
      .where(
        (chunk) =>
            chunk.plan.ground.length > 1 &&
            (!openOnly ||
                chunk.plan.loose == null && chunk.plan.movingPlatforms.isEmpty),
      )
      .map((chunk) => chunk.start + chunk.plan.ground.first.right);

  void debugStartAt(int level, {int phase = 1}) {
    if (level < 1) {
      throw ArgumentError.value(level, 'level', 'Must be positive');
    }
    if (phase < 0 || phase >= _stageLength) {
      throw ArgumentError.value(phase, 'phase', 'Must be between 0 and 6');
    }
    if (level == 1) {
      const sectionStarts = [0, 6, 14, 20, 33, 39, _levelOneBossIndex];
      debugStartAtLevelOneSegment(sectionStarts[phase]);
      return;
    }
    restart();
    final index = _endlessStartIndex + (level - 2) * _stageLength + phase;
    final start = _openingWidth + index * SegmentPlan.width;
    _adventureLevel = level;
    _nextChunk = index;
    _leftLimit = start;
    _x = _furthest = _checkpoint = start + 24;
    _y = _floor - _playerHeight;
    _cameraX = start;
    _cameraY = 0;
    _grounded = true;
    _syncChunks();
  }

  void debugStartAtLevelOneSegment(int segmentIndex) {
    if (segmentIndex < 0 || segmentIndex > _levelOneBossIndex) {
      throw RangeError.range(segmentIndex, 0, _levelOneBossIndex);
    }
    restart();
    final start = _openingWidth + segmentIndex * SegmentPlan.width;
    _adventureLevel = 1;
    _nextChunk = segmentIndex;
    _leftLimit = start;
    _x = _furthest = _checkpoint = start + 24;
    _isCrouched = false;
    _y = _floor - _playerHeight;
    _cameraX = start;
    _cameraY = 0;
    _grounded = true;
    _syncChunks();
  }

  void debugStartAtTemplate(int templateIndex) {
    if (templateIndex < 0 || templateIndex >= SegmentPlan.catalog.length) {
      throw RangeError.index(templateIndex, SegmentPlan.catalog);
    }
    restart();
    const level = 1;
    const index = 0;
    final start = _openingWidth;
    final plan = SegmentPlan.catalog[templateIndex];
    _firstPattern = plan.kind;
    _chunks.add(
      _CourseChunk(
        index,
        plan,
        1,
        AdventureWorld.valley,
        level: level,
        puzzle: null,
        boss: null,
        recovery: false,
        time: _worldTime,
      ),
    );
    _nextChunk = 1;
    _leftLimit = start;
    _x = _furthest = _checkpoint = start + 24;
    _y = _floor - _playerHeight;
    _cameraX = start;
    _cameraY = 0;
    _grounded = true;
    _syncChunks();
  }

  void _updateCrouch() {
    final wantsCrouch =
        crouch ||
        keys.contains(LogicalKeyboardKey.arrowDown) ||
        keys.contains(LogicalKeyboardKey.keyS);
    if (!_grounded) return;
    final heightDifference =
        _standingPlayerHeight - PlayerKinematics.crouchedHeight;
    if (wantsCrouch && !_isCrouched) {
      _isCrouched = true;
      _y += heightDifference;
    } else if (!wantsCrouch && _isCrouched) {
      final standing = Rect.fromLTWH(
        _x,
        _y - heightDifference,
        _playerWidth,
        _standingPlayerHeight,
      );
      if (_solids.every((solid) => !standing.overlaps(solid))) {
        _y -= heightDifference;
        _isCrouched = false;
      }
    }
  }

  void _step(double dt) {
    _worldTime += dt;
    _immunity = math.max(0, _immunity - dt);
    _updatePower(dt);
    final wasGrounded = _grounded;
    final wasHurt = _hurtTimer > 0;
    _hurtTimer = math.max(0, _hurtTimer - dt);
    if (wasHurt && _hurtTimer == 0) {
      _respawn();
      return;
    }
    _advanceMovingPlatforms(_worldTime);
    _updateCrouch();
    final previousBottom = _player.bottom;

    final movingLeft =
        left ||
        keys.contains(LogicalKeyboardKey.arrowLeft) ||
        keys.contains(LogicalKeyboardKey.keyA);
    final movingRight =
        right ||
        keys.contains(LogicalKeyboardKey.arrowRight) ||
        keys.contains(LogicalKeyboardKey.keyD);
    final direction = (movingRight ? 1 : 0) - (movingLeft ? 1 : 0);
    if (direction != 0) _facingRight = direction > 0;
    final maxSpeed = _activePower == PowerUp.hot
        ? 160.0
        : _isCrouched
        ? PlayerKinematics.crouchedRunSpeed
        : PlayerKinematics.runSpeed;
    if (!wasHurt) {
      final acceleration = direction == 0
          ? (_grounded
                ? PlayerKinematics.groundFriction
                : PlayerKinematics.airFriction)
          : (_grounded
                ? PlayerKinematics.groundAcceleration
                : PlayerKinematics.airAcceleration);
      _vx = _approach(_vx, direction * maxSpeed, acceleration * dt);
    } else {
      _vx = _approach(_vx, 0, 350 * dt);
    }
    _coyote = _grounded ? .10 : math.max(0, _coyote - dt);
    if (!wasHurt && _jumpBuffer > 0 && _coyote > 0) {
      _vy = _activePower == PowerUp.mustard
          ? -390
          : -PlayerKinematics.jumpSpeed;
      _variableJump = true;
      _grounded = false;
      _jumpBuffer = _coyote = _landTime = 0;
    }
    _jumpBuffer = math.max(0, _jumpBuffer - dt);
    if (_variableJump && !_jumpHeld && _vy < -140) {
      _vy = -140;
      _variableJump = false;
    }

    final previousX = _x;
    _moveHorizontal(_vx * dt);
    _vy = math.min(
      PlayerKinematics.terminalFallSpeed,
      _vy +
          (_vy < 0
                  ? PlayerKinematics.riseGravity
                  : PlayerKinematics.fallGravity) *
              dt,
    );
    final descending = _vy > 0;
    _moveVertical(_vy * dt);
    _furthest = math.max(_furthest, _x);
    if (_player.top > 245) {
      if (!wasHurt) _takeDamage(_player.center.dx);
      if (hud.value.lives > 0) {
        _hurtTimer = 0;
        _respawn();
      } else {
        _y = 194 - _playerHeight;
        _chicken.reset(CharacterClip.death);
      }
      return;
    }
    for (final chunk in _chunks) {
      chunk.updateLoose(_player, _grounded, dt);
      _updateAdventure(chunk, dt, previousBottom, descending && !wasHurt);
    }
    for (final chunk in _chunks) {
      if (chunk.hazardsAt(_worldTime).any(_player.overlaps) &&
          _immunity == 0 &&
          _activePower != PowerUp.legendary) {
        _takeDamage(_player.center.dx);
        break;
      }
    }
    for (final chunk in _chunks) {
      chunk.updateCannons(dt);
      for (final cannon in chunk.cannons) {
        for (final projectile in cannon.projectiles.toList()) {
          if (projectile.rect.overlaps(_player) &&
              _immunity == 0 &&
              _activePower != PowerUp.legendary) {
            cannon.projectiles.remove(projectile);
            _takeDamage(projectile.position.dx);
            break;
          }
        }
      }
      for (final pickup in chunk.pickups) {
        if (pickup.collected || !_player.overlaps(pickup.rect)) continue;
        pickup.collected = true;
        _award(75, life: pickup.heart, sauce: !pickup.heart);
      }
    }

    for (final chunk in _chunks) {
      for (final spring in chunk.springs) {
        if (_grounded && _player.overlaps(spring.rect) && !_springLatched) {
          _vy = -spring.impulse;
          _grounded = _variableJump = false;
          _coyote = 0;
          _springLatched = true;
        }
      }
    }
    if (_chunks.every(
      (chunk) =>
          chunk.springs.every((spring) => !_player.overlaps(spring.rect)),
    )) {
      _springLatched = false;
    }

    if (!wasHurt &&
        _grounded &&
        !_boostLatched &&
        _player.bottom == _boost.top &&
        _player.right > _boost.left &&
        _player.left < _boost.right) {
      _vy = -420;
      _grounded = _variableJump = false;
      _coyote = 0;
      _boostLatched = true;
    }
    if (_player.bottom < _boost.top - 2 ||
        _player.right <= _boost.left ||
        _player.left >= _boost.right) {
      _boostLatched = false;
    }

    _updateRewards(dt);
    _checkCheckpoint(_firstCheckpoint);
    _checkCheckpoint(_openingGate);
    for (final chunk in _chunks) {
      if (chunk.checkpoint != null) _checkCheckpoint(chunk.checkpoint!);
    }

    for (final enemy in _enemies) {
      final previousTop = enemy.hitbox.top;
      enemy.update(dt, target: _player);
      for (final projectile in enemy.projectiles.toList()) {
        if (projectile.rect.overlaps(_player) &&
            _immunity == 0 &&
            _activePower != PowerUp.legendary) {
          enemy.projectiles.remove(projectile);
          _takeDamage(enemy.hitbox.center.dx);
          break;
        }
      }
      if (enemy.defeated || !_player.overlaps(enemy.hitbox)) continue;
      if (descending &&
          previousBottom <= previousTop + 2 &&
          _player.bottom >= enemy.hitbox.top &&
          !wasHurt) {
        enemy.defeat();
        _award(200);
        _y = enemy.hitbox.top - _playerHeight;
        _vy = -238;
        _grounded = _variableJump = false;
        _coyote = 0;
      } else if (_immunity == 0 && _activePower != PowerUp.legendary) {
        _takeDamage(enemy.hitbox.center.dx);
      }
    }

    _landTime = !wasGrounded && _grounded
        ? CharacterClip.land.duration
        : math.max(0, _landTime - dt);
    _chicken.update(_playerClip((_x - previousX).abs() > .04), dt);
    _followCamera(dt);
  }

  void _advanceMovingPlatforms(double time) {
    final before = _player;
    final platforms = [for (final chunk in _chunks) ...chunk.movingPlatforms];
    final riders = platforms.where((platform) => platform.supports(before));
    for (final platform in platforms) {
      platform.update(time);
    }
    for (final platform in riders) {
      if (!platform.active || !platform.wasActive) continue;
      final delta = platform.movement;
      final candidate = _player.shift(delta);
      final blocked = _solids.any(
        (solid) => solid != platform.rect && candidate.overlaps(solid),
      );
      if (!blocked) {
        _x += delta.dx;
        _y += delta.dy;
      }
    }
  }

  void _updateAdventure(
    _CourseChunk chunk,
    double dt,
    double previousBottom,
    bool descending,
  ) {
    final puzzle = chunk.puzzle;
    final prize = puzzle?.update(_player, dt);
    switch (prize) {
      case PuzzlePrize.life:
        _award(275, life: true);
      case PuzzlePrize.secret:
        _award(350, sauce: true);
        _activatePower(PowerUp.legendary);
      case PuzzlePrize.power:
        _award(125);
      case null:
        break;
    }
    if (chunk.recovery &&
        !chunk.recovered &&
        _player.overlaps(chunk.recoveryItem)) {
      chunk.recovered = true;
      _award(50, life: true);
    }
    final boss = chunk.boss;
    if (boss == null) return;
    boss.update(dt, _player);
    if (boss.active && boss.checkpoint > _checkpoint)
      _checkpoint = boss.checkpoint;
    if (boss.stomp(_player, previousBottom, descending)) {
      _y = boss.body.top - _playerHeight;
      _vy = -238;
      _grounded = _variableJump = false;
      _coyote = 0;
      if (boss.cleared) {
        _award(500, sauce: true, life: true);
        _adventureLevel = boss.level + 1;
        _checkpoint = chunk.end - 15;
      }
    } else if (_immunity == 0 &&
        _activePower != PowerUp.legendary &&
        boss.damages(_player)) {
      _takeDamage(boss.body.center.dx);
    }
  }

  void _checkCheckpoint(double marker) {
    if (marker > _checkpoint && (_player.center.dx - marker).abs() <= 11) {
      _checkpoint = marker;
    }
  }

  void _moveHorizontal(double dx) {
    if (dx == 0) return;
    final before = _player;
    for (final chunk in _chunks) {
      chunk.puzzle?.push(before, dx);
    }
    var target = math.max(_leftLimit, _x + dx);
    for (final solid in _solids) {
      if (before.bottom <= solid.top || before.top >= solid.bottom) continue;
      if (dx > 0 && before.right <= solid.left) {
        target = math.min(target, solid.left - _playerWidth);
      } else if (dx < 0 && before.left >= solid.right) {
        target = math.max(target, solid.right);
      }
    }
    _x = target;
    if ((_x - before.left - dx).abs() > .001) _vx = 0;
  }

  void _moveVertical(double dy) {
    final before = _player;
    var target = _y + dy;
    Rect? contact;
    _grounded = false;
    for (final solid in _solids) {
      if (dy >= 0 &&
          _chunks.any((chunk) => chunk.tunnelRoofs.contains(solid))) {
        continue;
      }
      if (before.right <= solid.left || before.left >= solid.right) continue;
      if (dy >= 0 &&
          before.bottom <= solid.top + .00001 &&
          target + _playerHeight >= solid.top &&
          (contact == null || solid.top < contact.top)) {
        target = solid.top - _playerHeight;
        contact = solid;
      } else if (dy < 0 &&
          before.top >= solid.bottom - .00001 &&
          target <= solid.bottom &&
          (contact == null || solid.bottom > contact.bottom)) {
        target = solid.bottom;
        contact = solid;
      }
    }
    _y = target;
    if (contact == null) return;
    _vy = 0;
    _variableJump = false;
    _grounded = dy >= 0;
    if (!_grounded) {
      for (final chunk in _chunks) {
        chunk.puzzle?.bump(contact, _player);
      }
      for (final block in _blocks) {
        if (block.rect == contact) block.used = true;
      }
    }
  }

  void _updateRewards(double dt) {
    for (final block in _blocks) {
      if (!block.used || block.collected) continue;
      block.rise = math.min(1, block.rise + dt * 4);
      if (block.rise == 1 && _player.overlaps(block.sauce)) {
        block.collected = true;
        block.pickupTime = _worldTime;
        _award(100, sauce: true);
        if (block.power != null) _activatePower(block.power!);
      }
    }
    if (!_secretFound && _player.overlaps(_secret)) {
      _secretFound = true;
      _award(350, sauce: true);
      _activatePower(PowerUp.legendary);
    }
  }

  void _award(int points, {bool sauce = false, bool life = false}) {
    final state = hud.value;
    hud.value = (
      score: state.score + points,
      sauces: state.sauces + (sauce ? 1 : 0),
      lives: life ? math.min(startingLives, state.lives + 1) : state.lives,
    );
  }

  void _takeDamage(double enemyX) {
    final state = hud.value;
    final lives = state.lives - 1;
    _immunity = 1.65;
    _hurtTimer = .32;
    _jumpBuffer = _coyote = 0;
    _variableJump = false;
    _vx = _player.center.dx < enemyX ? -110 : 110;
    _vy = -115;
    _grounded = false;
    hud.value = (score: state.score, sauces: state.sauces, lives: lives);
  }

  void _respawn() {
    for (final chunk in _chunks) {
      chunk.puzzle?.resetAttempt();
      chunk.boss?.resetAttempt();
    }
    _x = debugCheckpoint ? _checkpoint - _playerWidth / 2 : _startX;
    _isCrouched = false;
    _y = _floor - _playerHeight;
    _vx = _vy = _coyote = _jumpBuffer = _landTime = 0;
    _grounded = true;
    _facingRight = true;
    _variableJump = false;
    _springLatched = false;
    _immunity = 1.5;
    _boostLatched = false;
    _chicken.reset(CharacterClip.idle);
    _cameraX = math.max(_leftLimit, _x - 145);
    _cameraY = 0;
  }

  void _followCamera(double dt) {
    final lookAhead = reducedMotion ? 0.0 : _vx * .24;
    var targetX = math.max(_leftLimit, _x - 145 + lookAhead);
    if (_pendingArena case final boss? when !boss.cleared) {
      targetX = math.min(targetX, boss.start);
    }
    final targetY = (_y - 25).clamp(-74.0, 0.0);
    _cameraX += (targetX - _cameraX) * (1 - math.exp(-7 * dt));
    _cameraY += (targetY - _cameraY) * (1 - math.exp(-5 * dt));
  }

  void _activatePower(PowerUp power) {
    _activePower = power;
    _powerTime = power.duration;
    activePower.value = (power: power, seconds: _powerTime.ceil());
  }

  void _updatePower(double dt) {
    final power = _activePower;
    if (power == null) return;
    _powerTime = math.max(0, _powerTime - dt);
    if (_powerTime == 0) {
      _activePower = null;
      activePower.value = null;
    } else {
      activePower.value = (power: power, seconds: _powerTime.ceil());
    }
  }

  static double _approach(double value, double target, double delta) =>
      value < target
      ? math.min(target, value + delta)
      : math.max(target, value - delta);

  CharacterClip _playerClip(bool moving) {
    if (hud.value.lives == 0) return CharacterClip.death;
    if (_hurtTimer > 0) return CharacterClip.hurt;
    if (_isCrouched) return CharacterClip.crouch;
    if (!_grounded) return _vy < 0 ? CharacterClip.jump : CharacterClip.fall;
    if (_landTime > 0) return CharacterClip.land;
    if (!moving) return CharacterClip.idle;
    return _vx.abs() >= 108 ? CharacterClip.run : CharacterClip.walk;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.save();
    canvas.scale(size.x / sceneWidth, size.y / sceneHeight);
    const viewport = Rect.fromLTWH(0, 0, sceneWidth, sceneHeight);
    canvas.clipRect(viewport, doAntiAlias: false);
    final cameraX = _cameraX.roundToDouble();
    final visualTime = reducedMotion ? 0.0 : _worldTime;
    final climate = CourseClimate.at((_furthest - _startX) / _pixelsPerMeter);
    final world = _chunks
        .where(
          (chunk) =>
              _player.center.dx >= chunk.start && _player.center.dx < chunk.end,
        )
        .firstOrNull
        ?.world;
    final stageLight = world == null
        ? null
        : Color.lerp(climate.light, world.tint, .53);
    _worldArt.drawBackdrop(
      canvas,
      viewport,
      cameraX,
      visualTime,
      climate,
      light: stageLight,
    );
    canvas.save();
    canvas.translate(-cameraX, -_cameraY.roundToDouble());
    if (_leftLimit == 0 && cameraX < _openingWidth) {
      canvas.drawPicture(_terrain);
    }
    ArenaBoss? overlay;
    for (final chunk in _chunks) {
      if (chunk.end <= cameraX || chunk.start >= cameraX + sceneWidth) continue;
      chunk.picture ??= _worldArt.bakeSegment(chunk.plan, chunk.index);
      canvas.save();
      canvas.translate(chunk.start, 0);
      canvas.drawPicture(chunk.picture!);
      canvas.restore();
      for (final hazard in chunk.hazardVolumes) {
        _worldArt.drawHazardVolume(canvas, hazard, visualTime);
      }
      for (final platform in chunk.movingPlatforms) {
        _worldArt.drawMovingPlatform(
          canvas,
          platform.rect,
          chunk.world.tint,
          active: platform.active,
        );
      }
      for (final trap in chunk.risingTraps) {
        if (trap.activeAt(visualTime) || trap.warningAt(visualTime)) {
          _worldArt.drawRisingTrap(
            canvas,
            trap.rect,
            warning: trap.warningAt(visualTime),
          );
        }
      }
      for (final cannon in chunk.cannons) {
        _worldArt.drawCannon(
          canvas,
          cannon.rect,
          direction: cannon.plan.direction,
          warning: cannon.warning,
        );
        for (final projectile in cannon.projectiles) {
          _worldArt.drawProjectile(canvas, projectile.rect);
        }
      }
      for (final pickup in chunk.pickups) {
        if (pickup.collected) continue;
        if (pickup.heart) {
          _adventureArt.prize(canvas, pickup.rect, AdventureArt.red);
        } else {
          _worldArt.drawSprite(
            canvas,
            WorldSprite.sauce,
            pickup.rect.topLeft,
            frame: (visualTime * 5).floor(),
          );
        }
      }
      if (chunk.plan.dynamicBossPlatforms) {
        for (final ledge in chunk.plan.ledges) {
          final platform = ledge.shift(Offset(chunk.start, 0));
          final boss = chunk.boss;
          final warning = boss?.willCollapse(platform) ?? false;
          if (boss?.isCollapsing(platform) ?? false) continue;
          _worldArt.drawArenaPlatform(
            canvas,
            platform,
            chunk.world.tint,
            warning: warning,
          );
        }
      }
      for (final spring in chunk.springs) {
        _worldArt.drawSpring(canvas, spring.rect, visualTime);
      }
      if (chunk.level > 1 && chunk.index % _stageLength == 0) {
        _adventureArt.sign(
          canvas,
          '${chunk.level}  ${chunk.world.label}',
          chunk.start + 27,
          86,
          chunk.world.tint,
        );
      }
      if (chunk.plan.sectionTitle case final title?) {
        _adventureArt.sign(
          canvas,
          title,
          chunk.start + 24,
          68,
          chunk.world.tint,
        );
      }
      if (chunk.plan.routeLabel case final label?) {
        _adventureArt.sign(
          canvas,
          label,
          chunk.start + 24,
          86,
          chunk.world.tint,
        );
      }
      if (chunk.puzzle case final puzzle?) _adventureArt.puzzle(canvas, puzzle);
      if (chunk.recovery && !chunk.recovered) {
        _adventureArt.sign(
          canvas,
          'Recuperación',
          chunk.start + 75,
          117,
          AdventureArt.green,
        );
        _adventureArt.prize(canvas, chunk.recoveryItem, AdventureArt.red);
      }
      if (chunk.boss case final boss?) {
        _adventureArt.arena(canvas, boss, visualTime, reducedMotion);
        if (boss.active || boss.cleared && boss.elapsed < 1.6) overlay = boss;
      }
      final loose = chunk.loose;
      if (loose != null && chunk.looseVisible) {
        _worldArt.drawLoose(canvas, loose, chunk.looseWarning);
      }
      final marker = chunk.checkpoint;
      if (marker != null) {
        _worldArt.drawCheckpoint(
          canvas,
          marker,
          _floor,
          active: _checkpoint >= marker,
        );
      }
    }
    for (final block in _blocks) {
      if (block.rect.right < cameraX - 25 ||
          block.rect.left > cameraX + sceneWidth + 25) {
        continue;
      }
      final frame = (visualTime * 5 + block.rect.left / 19).floor();
      _worldArt.drawSprite(
        canvas,
        block.used ? WorldSprite.emptyCrate : WorldSprite.crate,
        block.rect.topLeft,
        frame: frame,
      );
      if (!block.used && block.power != null) {
        _worldArt.drawPowerMark(canvas, block.rect, block.power!.color);
      }
      if (block.used && !block.collected) {
        _worldArt.drawSprite(
          canvas,
          WorldSprite.sauce,
          block.sauce.topLeft.roundToPixel(),
          frame: frame,
        );
        if (block.power != null) {
          _worldArt.drawPowerMark(
            canvas,
            block.sauce.shift(const Offset(-3, 0)),
            block.power!.color,
          );
        }
      }
      final pickupTime = block.pickupTime;
      if (!reducedMotion && pickupTime != null) {
        final animationFrame = ((_worldTime - pickupTime) * 10).floor();
        if (animationFrame < WorldSprite.token.frames) {
          _worldArt.drawSprite(
            canvas,
            WorldSprite.token,
            block.sauce.topLeft.roundToPixel() -
                Offset(2, 5.0 * animationFrame),
            frame: animationFrame,
          );
        }
      }
    }
    if (_leftLimit == 0) _drawDecor(canvas, cameraX);

    if (!_secretFound && (_player.center - _secret.center).distance < 79) {
      _worldArt.drawSprite(
        canvas,
        WorldSprite.sauce,
        _secret.topLeft,
        frame: (visualTime * 5).floor(),
      );
      _worldArt.drawPowerMark(
        canvas,
        _secret.shift(const Offset(-3, 0)),
        PowerUp.legendary.color,
      );
    }
    _worldArt.drawCheckpoint(
      canvas,
      _firstCheckpoint,
      _floor,
      active: _checkpoint >= _firstCheckpoint,
    );
    _worldArt.drawBoost(canvas, _boost, (visualTime * 7).floor());
    for (final pepperEnemy in _enemies) {
      if (pepperEnemy.hidden) continue;
      if (pepperEnemy.food case final food?) {
        _adventureArt.enemy(
          canvas,
          food,
          pepperEnemy.rect.bottomCenter,
          reducedMotion ? 0 : pepperEnemy.animation.elapsed,
          moving: pepperEnemy.moving,
          defeated: pepperEnemy.defeated,
          flip: pepperEnemy.shooter != null
              ? _player.center.dx < pepperEnemy.rect.center.dx
              : pepperEnemy.direction < 0,
        );
        if (pepperEnemy.shotWarning) {
          pixelRect(
            canvas,
            pepperEnemy.rect.left + 7,
            pepperEnemy.rect.top - 4,
            6,
            3,
            const Color(0xffffd477),
          );
        }
        for (final projectile in pepperEnemy.projectiles) {
          _worldArt.drawProjectile(canvas, projectile.rect);
        }
        continue;
      }
      pepperEnemy.animation.draw(
        canvas,
        _characters,
        _pixelPaint,
        CharacterAnimation.pepperBounds,
        pepperEnemy.rect.bottomCenter,
        flip: pepperEnemy.direction < 0,
        reducedMotion: reducedMotion,
      );
    }
    if (_leftLimit == 0) {
      _worldArt.drawMilestone(
        canvas,
        _openingGate,
        _floor,
        (visualTime * 6).floor() % 4,
      );
    }

    final visible =
        reducedMotion ||
        hud.value.lives == 0 ||
        _immunity == 0 ||
        _hurtTimer > 0 ||
        (_immunity * 12).floor().isEven;
    if (visible) {
      if (_grounded) {
        pixelRect(
          canvas,
          _x + 1,
          _y + _playerHeight - 1,
          _playerWidth - 2,
          2,
          const Color(0x44000000),
        );
      }
      _chicken.draw(
        canvas,
        _characters,
        _pixelPaint,
        CharacterAnimation.chickenBounds,
        _player.bottomCenter,
        // The chicken atlas is authored facing left.
        flip: _facingRight,
        reducedMotion: reducedMotion,
      );
    }
    canvas.restore();
    if (overlay != null) _adventureArt.health(canvas, overlay);
    canvas.restore();
  }

  void _drawDecor(Canvas canvas, double cameraX) {
    for (final decor in _decor) {
      if (decor.x + 24 < cameraX || decor.x > cameraX + sceneWidth) continue;
      switch (decor.kind) {
        case 'ketchup':
          pixelSprite(
            canvas,
            ketchupBottle,
            ketchupPalette,
            decor.x,
            decor.y,
            scale: 1,
          );
        case 'mustard':
          pixelSprite(
            canvas,
            mustardBottle,
            mustardPalette,
            decor.x,
            decor.y,
            scale: 1,
          );
        case 'jar':
          pixelSprite(canvas, jar, jarPalette, decor.x, decor.y, scale: 1);
        case 'lemon':
          pixelSprite(canvas, lemon, lemonPalette, decor.x, decor.y, scale: 1);
      }
    }
  }
}

class _Decor {
  const _Decor(this.kind, this.x, this.y);

  final String kind;
  final double x;
  final double y;
}

class _SauceBlock {
  _SauceBlock(this.rect, this.ground, [this.power]);

  final Rect rect;
  final double ground;
  final PowerUp? power;
  bool used = false;
  bool collected = false;
  double rise = 0;
  double? pickupTime;

  Rect get sauce {
    final lift = 15 * math.sin(math.pi * rise);
    return Rect.fromLTWH(
      (rect.left + 3 - 21 * rise).roundToDouble(),
      rect.top - 18 + (ground - rect.top) * rise * rise - lift,
      12,
      18,
    );
  }
}

class _Enemy {
  _Enemy(
    this.start,
    this.end,
    this.ground, {
    this.pickle = false,
    this.speedScale = 1,
    this.food,
    this.shooter,
  }) : x = start,
       animation = CharacterAnimation(
         pickle ? CharacterClip.pickleIdle : CharacterClip.pepperIdle,
       );

  final double start;
  final double end;
  final double ground;
  final bool pickle;
  final double speedScale;
  final FoodEnemy? food;
  final CourseShooterPlan? shooter;
  bool get moving => _wait <= 0;
  double _motionTime = 0;
  double _shotTimer = 1;
  final CharacterAnimation animation;
  final projectiles = <_CourseProjectile>[];
  double x;
  double lift = 0;
  double _jumpVelocity = 0;
  double _wait = .2;
  double _hopTimer = .8;
  int direction = 1;
  bool defeated = false;

  Rect get rect => Rect.fromLTWH(x, ground - 18 - lift, 20, 18);
  Rect get hitbox => Rect.fromLTRB(x + 2, rect.top + 4, x + 18, rect.bottom);
  bool get shotWarning => shooter != null && _shotTimer <= .55;
  bool get hidden =>
      defeated && animation.elapsed >= animation.clip.duration + .18;
  CharacterClip get _idle =>
      pickle ? CharacterClip.pickleIdle : CharacterClip.pepperIdle;

  void update(double dt, {Rect? target}) {
    if (defeated) {
      lift = math.max(0, lift - 150 * dt);
      animation.update(animation.clip, dt);
      return;
    }
    _motionTime += dt;
    final motion = food?.motion;
    if (motion == FoodMotion.flutter) {
      lift = 19 + 11 * math.sin(_motionTime * 4.2);
    } else if (pickle || motion == FoodMotion.hop) {
      _hopTimer -= dt;
      if (lift == 0 && _hopTimer <= 0) {
        _jumpVelocity = 145;
        _hopTimer = 1.6;
      }
      lift = math.max(0, lift + _jumpVelocity * dt);
      _jumpVelocity = lift > 0 ? _jumpVelocity - 650 * dt : 0;
    }
    if (_wait > 0) {
      _wait -= dt;
      animation.update(_idle, dt);
      return;
    }
    if (shooter == null) {
      final speed = switch (motion) {
        FoodMotion.charge => _motionTime % 1.9 < .5 ? 68.0 : 28.0,
        FoodMotion.flutter => 35.0,
        FoodMotion.hop => 42.0,
        _ => pickle ? 42.0 : 34.0,
      };
      x = (x + direction * speed * speedScale * dt).clamp(start, end);
      if (x == end || x == start) {
        direction = x == end ? -1 : 1;
        _wait = .17;
      }
    }
    final shooterPlan = shooter;
    if (shooterPlan != null) {
      _shotTimer = math.max(0, _shotTimer - dt);
      if (_shotTimer == 0) {
        final player = target;
        if (player != null &&
            (player.center - rect.center).distance <= shooterPlan.range) {
          final delta = player.center - rect.center;
          final distance = delta.distance;
          if (distance > 0) {
            projectiles.add(
              _CourseProjectile(
                rect.center,
                delta / distance * shooterPlan.speed,
              ),
            );
          }
          _shotTimer = shooterPlan.interval;
        } else {
          _shotTimer = .2;
        }
      }
      for (final projectile in projectiles) {
        projectile.update(dt);
      }
      projectiles.removeWhere((projectile) => projectile.expired);
    }
    animation.update(
      pickle ? CharacterClip.picklePatrol : CharacterClip.patrol,
      dt,
    );
  }

  void defeat() {
    defeated = true;
    projectiles.clear();
    animation.reset(
      pickle ? CharacterClip.pickleDefeat : CharacterClip.pepperDefeat,
    );
  }

  void rest(double dt) {
    if (defeated) {
      update(dt);
    } else {
      animation.update(_idle, dt);
    }
  }

  void reset() {
    x = start;
    direction = 1;
    lift = _jumpVelocity = 0;
    _wait = .2;
    _hopTimer = .8;
    _motionTime = 0;
    _shotTimer = 1;
    projectiles.clear();
    defeated = false;
    animation.reset(_idle);
  }
}

class _CourseMovingPlatform {
  _CourseMovingPlatform(this.plan, this.offsetX, double time)
    : rect = plan.positionAt(time, offsetX: offsetX),
      previousRect = plan.positionAt(time, offsetX: offsetX),
      active = plan.activeAt(time),
      wasActive = plan.activeAt(time);

  final MovingPlatformPlan plan;
  final double offsetX;
  Rect rect;
  Rect previousRect;
  bool active;
  bool wasActive;

  Offset get movement => rect.topLeft - previousRect.topLeft;

  bool supports(Rect player) =>
      wasActive &&
      (player.bottom - previousRect.top).abs() <= 1 &&
      player.right > previousRect.left &&
      player.left < previousRect.right;

  void update(double time) {
    previousRect = rect;
    wasActive = active;
    rect = plan.positionAt(time, offsetX: offsetX);
    active = plan.activeAt(time);
  }
}

class _CourseRisingTrap {
  const _CourseRisingTrap(this.plan, this.offsetX);

  final RisingTrapPlan plan;
  final double offsetX;

  bool warningAt(double time) => plan.warningAt(time);
  bool activeAt(double time) => plan.activeAt(time);

  Rect get rect => Rect.fromLTWH(
    plan.x + offsetX,
    SegmentPlan.floor - plan.height,
    plan.width,
    plan.height,
  );
}

class _CourseProjectile {
  _CourseProjectile(this.position, this.velocity, {this.lifetime = 4})
    : origin = position;

  Offset position;
  final Offset velocity;
  final Offset origin;
  final double lifetime;
  double elapsed = 0;
  bool get expired =>
      elapsed >= lifetime ||
      position.dx < origin.dx - lifetime * velocity.dx.abs() ||
      position.dx > origin.dx + lifetime * velocity.dx.abs();
  Rect get rect => Rect.fromCenter(center: position, width: 7, height: 7);

  void update(double dt) {
    position += velocity * dt;
    elapsed += dt;
  }
}

class _CourseCannon {
  _CourseCannon(this.plan, this.offsetX, double time)
    : timer =
          (plan.interval - (time + plan.phase) % plan.interval) % plan.interval;

  final CourseCannonPlan plan;
  final double offsetX;
  final projectiles = <_CourseProjectile>[];
  double timer;

  Rect get rect => Rect.fromLTWH(offsetX + plan.x, plan.laneY - 9, 22, 18);
  bool get warning => timer <= .55;

  void update(double dt) {
    timer -= dt;
    if (timer <= 0) {
      final muzzle = Offset(rect.center.dx + plan.direction * 12, plan.laneY);
      projectiles.add(
        _CourseProjectile(
          muzzle,
          Offset(plan.direction * plan.speed, 0),
          lifetime: plan.range / plan.speed,
        ),
      );
      timer += plan.interval;
    }
    for (final projectile in projectiles) {
      projectile.update(dt);
    }
    projectiles.removeWhere((projectile) => projectile.expired);
  }
}

class _CoursePickup {
  _CoursePickup(CoursePickupPlan plan, double offsetX)
    : rect = plan.rect.shift(Offset(offsetX, 0)),
      heart = plan.heart;

  final Rect rect;
  final bool heart;
  bool collected = false;
}

class _CourseChunk {
  _CourseChunk(
    this.index,
    this.plan,
    int difficulty,
    this.world, {
    required this.level,
    required this.puzzle,
    required this.boss,
    required this.recovery,
    required double time,
  }) {
    final offset = Offset(start, 0);
    platforms = [
      for (final rect in [...plan.ground, ...plan.ledges, ...plan.tunnelRoofs])
        rect.shift(offset),
    ];
    tunnelRoofs = [for (final roof in plan.tunnelRoofs) roof.shift(offset)];
    loose = plan.loose?.shift(offset);
    movingPlatforms = [
      for (final platform in plan.movingPlatforms)
        _CourseMovingPlatform(platform, start, time),
    ];
    risingTraps = [
      for (final trap in plan.risingTraps) _CourseRisingTrap(trap, start),
    ];
    cannons = [
      for (final cannon in plan.cannons) _CourseCannon(cannon, start, time),
    ];
    pickups = [for (final pickup in plan.pickups) _CoursePickup(pickup, start)];
    hazardVolumes = [
      for (final hazard in plan.hazardVolumes) hazard.rect.shift(offset),
    ];
    springs = [
      for (final spring in plan.springs)
        CourseSpringPlan(spring.rect.shift(offset), impulse: spring.impulse),
    ];
    blocks = [
      for (final box in plan.boxes)
        _SauceBlock(
          Rect.fromLTWH(start + box.x, box.y, 18, 18),
          box.floor,
          box.power < 0 ? null : PowerUp.values[box.power],
        ),
    ];
    enemies = [
      for (final (slot, enemy) in plan.enemies.indexed)
        _Enemy(
          start + enemy.left,
          start + enemy.right,
          enemy.floor,
          food: _food(index + slot),
          speedScale: 1 + (difficulty - 1) * .045,
        ),
      for (final shooter in plan.shooters)
        _Enemy(
          start + shooter.x,
          start + shooter.x,
          shooter.floor,
          food: shooter.enemy,
          shooter: shooter,
        ),
      if (difficulty >= 5 && plan.kind == SegmentKind.gap)
        _Enemy(
          start + 235,
          start + 259,
          SegmentPlan.floor,
          food: _food(index + 2),
          speedScale: 1 + (difficulty - 1) * .045,
        ),
    ];
    if (level > AdventureWorld.values.length &&
        index % CravGame._stageLength == 2) {
      final support = plan.ground
          .where((platform) => platform.top == SegmentPlan.floor)
          .lastOrNull;
      if (support != null && support.width >= 150) {
        for (var x = support.left + 96; x <= support.right - 32; x += 24) {
          final clearOfGeometry =
              plan.ledges.every(
                (ledge) => x + 24 <= ledge.left || x >= ledge.right,
              ) &&
              plan.boxes.every((box) => x + 24 <= box.x || x >= box.x + 18);
          if (clearOfGeometry) {
            risingTraps.add(
              _CourseRisingTrap(
                RisingTrapPlan(x, phase: (index * .41) % 3.1),
                start,
              ),
            );
            break;
          }
        }
        final shooterX = support.right - 27;
        if (enemies.every(
          (enemy) =>
              enemy.shooter != null || (enemy.start - shooterX).abs() > 32,
        )) {
          enemies.add(
            _Enemy(
              start + shooterX,
              start + shooterX,
              SegmentPlan.floor,
              food: FoodEnemy
                  .byWorld[(world.index + 1) % AdventureWorld.values.length]
                  .first,
              shooter: CourseShooterPlan(
                shooterX,
                SegmentPlan.floor,
                enemy: FoodEnemy
                    .byWorld[(world.index + 1) % AdventureWorld.values.length]
                    .first,
                interval: 2.2,
              ),
            ),
          );
        }
      }
    }
  }

  final int index;
  final SegmentPlan plan;
  final AdventureWorld world;
  final int level;
  final SegmentPuzzle? puzzle;
  final ArenaBoss? boss;
  final bool recovery;
  bool recovered = false;
  Rect get recoveryItem => Rect.fromLTWH(start + 141, 163, 16, 19);

  FoodEnemy _food(int index) {
    final roster = FoodEnemy.byWorld[world.index];
    return roster[index % roster.length];
  }

  late final List<Rect> platforms;
  late final List<Rect> tunnelRoofs;
  late final List<_SauceBlock> blocks;
  late final List<_Enemy> enemies;
  late final List<_CourseMovingPlatform> movingPlatforms;
  late final List<_CourseRisingTrap> risingTraps;
  late final List<_CourseCannon> cannons;
  late final List<_CoursePickup> pickups;
  late final List<Rect> hazardVolumes;
  late final List<CourseSpringPlan> springs;
  late final Rect? loose;
  Picture? picture;
  double _loadedTime = 0;
  double _cooldown = 0;

  double get start => CravGame._openingWidth + index * SegmentPlan.width;
  double get end => start + SegmentPlan.width;
  double? get checkpoint => index.isEven ? start + 30 : null;
  bool get looseVisible => _cooldown == 0;
  bool get looseWarning => _loadedTime > 0;
  Iterable<Rect> get solids sync* {
    for (final platform in platforms) {
      if (boss?.isCollapsing(platform) ?? false) continue;
      yield platform;
    }
    for (final platform in movingPlatforms) {
      if (platform.active) yield platform.rect;
    }
    if (puzzle case final puzzle?) yield* puzzle.solids;
    if (boss case final boss?) yield* boss.solids;
    final ledge = loose;
    if (ledge != null && looseVisible) yield ledge;
  }

  void updateCannons(double dt) {
    for (final cannon in cannons) {
      cannon.update(dt);
    }
  }

  Iterable<Rect> hazardsAt(double time) sync* {
    yield* hazardVolumes;
    for (final trap in risingTraps) {
      if (trap.activeAt(time)) yield trap.rect;
    }
  }

  void updateLoose(Rect player, bool grounded, double dt) {
    final ledge = loose;
    if (ledge == null) return;
    if (_cooldown > 0) {
      _cooldown = math.max(player.overlaps(ledge) ? dt : 0, _cooldown - dt);
      return;
    }
    if (grounded &&
        player.bottom == ledge.top &&
        player.right > ledge.left &&
        player.left < ledge.right) {
      _loadedTime += dt;
      if (_loadedTime >= .42) {
        _loadedTime = 0;
        _cooldown = 2.3;
      }
    } else {
      _loadedTime = 0;
    }
  }
}

extension on Offset {
  Offset roundToPixel() => Offset(dx.roundToDouble(), dy.roundToDouble());
}
