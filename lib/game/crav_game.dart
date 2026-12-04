import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'adventure.dart';
import 'adventure_art.dart';
import 'campaign_progress.dart';
import 'character_animation.dart';
import 'distance_record.dart';
import 'endless_course.dart';
import 'game_chapter.dart';
import 'game_audio_cues.dart';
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
  CravGame({
    int? seed,
    GameChapter chapter = GameChapter.valley,
    this.saveProgress = true,
    this.onSound,
    this.onTrack,
  }) : chapter = chapter,
       _openingPlatforms = _platformsFor(chapter),
       _openingBlocks = _blocksFor(chapter),
       _bricks = _bricksFor(chapter),
       _openingEnemies = _enemiesFor(chapter),
       _decor = _decorFor(chapter);

  final ValueChanged<GameSound>? onSound;
  final ValueChanged<GameTrack>? onTrack;
  double _stepDistance = 0;
  bool _rescueSoundPlayed = false;

  void _projectileSound(Offset origin) {
    if ((origin.dx - _player.center.dx).abs() < 180) {
      onSound?.call(GameSound.projectile);
    }
  }

  static const sceneWidth = 384.0;
  static const sceneHeight = 216.0;
  static const startingLives = 3;
  static const _startX = 27.0;
  static const _pixelsPerMeter = 4.0;
  static const _retreat = SegmentPlan.width * 2;
  static const _floor = 183.0;
  static const _tile = 18.0;
  static const _playerWidth = PlayerKinematics.width;
  static const _standingPlayerHeight = PlayerKinematics.height;
  static const _valleyBurger = Rect.fromLTWH(320, 130, 86, 53);
  static const _forestLog = Rect.fromLTWH(338, 150, 84, 33);

  static const _fixedStep = PlayerKinematics.step;

  final GameChapter chapter;
  final bool saveProgress;
  bool _startedAtDebugSegment = false;
  Future<void>? progressSave;
  bool get savesCampaignProgress => saveProgress && !_startedAtDebugSegment;
  double get _openingWidth => chapter.openingWidth;
  int get _bossIndex => chapter.bossIndex;
  int get _exitIndex => chapter.exitIndex;
  double get _chapterEnd => chapter.chapterEnd;
  double get finishX => chapter.finishX;
  double get _firstCheckpoint => chapter.openingCheckpoint;
  SegmentPlan get _exitPlan => chapter.exit;
  Rect get _boost => chapter.isValley
      ? const Rect.fromLTWH(378, 130, 19, 2)
      : const Rect.fromLTWH(370, 150, 19, 2);
  Rect get _secret => chapter.isValley
      ? const Rect.fromLTWH(383, 64, 12, 18)
      : const Rect.fromLTWH(360, 84, 12, 18);
  Rect? get _landmark => chapter.isValley ? _valleyBurger : null;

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
  final _recordStore = const DistanceRecord();
  int _record = 0;
  int _recordAtStart = 0;
  int _submittedRecord = 0;
  double _furthest = _startX;
  double _checkpoint = _startX;
  ArenaBoss? _pendingArena;
  final _chunks = <_CourseChunk>[];
  int _nextChunk = 0;
  double _leftLimit = 0;

  final showResult = ValueNotifier(false);
  bool chapterComplete = false;
  bool fragmentRecovered = false;
  int get elapsedSeconds => _worldTime.floor();
  final progress = ValueNotifier(0);
  final playerPaused = ValueNotifier(false);
  final activePower = ValueNotifier<({PowerUp power, int seconds})?>(null);
  final keys = <LogicalKeyboardKey>{};
  bool left = false;
  bool right = false;
  bool crouch = false;
  bool orientationBlocked = false;
  bool reducedMotion = false;
  bool _jumpHeld = false;
  double _jumpBuffer = 0;

  final List<Rect> _openingPlatforms;
  final List<_SauceBlock> _openingBlocks;

  /// Ladrillos decorativos que también son sólidos, como en la referencia.
  final List<Rect> _bricks;

  /// Botellas, tarros, limones, enredaderas y helechos del escenario.
  final List<_Decor> _decor;

  final List<_Enemy> _openingEnemies;

  static List<Rect> _platformsFor(GameChapter chapter) => chapter.isKitchen
      ? const [
          Rect.fromLTWH(0, _floor, 384, 33),
          Rect.fromLTWH(198, 155, 62, 12),
        ]
      : chapter.isValley
      ? const [
          Rect.fromLTWH(0, _floor, 512, 33),
          Rect.fromLTWH(210, 159, 64, 24),
          Rect.fromLTWH(292, 159, 28, 24),
          _valleyBurger,
        ]
      : const [
          Rect.fromLTWH(0, _floor, 448, 33),
          Rect.fromLTWH(196, 159, 64, 24),
          Rect.fromLTWH(278, 159, 30, 24),
          _forestLog,
        ];

  static List<_SauceBlock> _blocksFor(GameChapter chapter) => chapter.isKitchen
      ? [_SauceBlock(const Rect.fromLTWH(74, 109, _tile, _tile), _floor)]
      : chapter.isValley
      ? [
          _SauceBlock(const Rect.fromLTWH(65, 110, _tile, _tile), _floor),
          _SauceBlock(
            const Rect.fromLTWH(440, 110, _tile, _tile),
            _floor,
            PowerUp.hot,
          ),
        ]
      : [
          _SauceBlock(const Rect.fromLTWH(65, 110, _tile, _tile), _floor),
          _SauceBlock(
            const Rect.fromLTWH(120, 110, _tile, _tile),
            _floor,
            PowerUp.hot,
          ),
        ];

  static List<Rect> _bricksFor(GameChapter chapter) => chapter.isValley
      ? const [
          Rect.fromLTWH(216, 90, _tile, _tile),
          Rect.fromLTWH(234, 90, _tile, _tile),
        ]
      : const [];

  static List<_Decor> _decorFor(GameChapter chapter) => chapter.isKitchen
      ? const []
      : chapter.isValley
      ? const [
          _Decor('ketchup', 58, 162),
          _Decor('mustard', 70, 162),
          _Decor('lemon', 154, 173),
          _Decor('jar', 250, 138),
          _Decor('ketchup', 333, 109),
          _Decor('mustard', 345, 109),
          _Decor('ketchup', 428, 162),
          _Decor('mustard', 440, 162),
          _Decor('lemon', 490, 173),
        ]
      : const [
          _Decor('vine', 150, 18),
          _Decor('fern', 74, 176),
          _Decor('vine', 296, 26),
          _Decor('fern', 214, 176),
          _Decor('vine', 414, 14),
          _Decor('fern', 330, 144),
        ];

  static List<_Enemy> _enemiesFor(GameChapter chapter) => [
    if (!chapter.isKitchen) _Enemy(116, 144, _floor),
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
  bool _respawnAfterHurt = true;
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
      'corteza.png',
    ]);
    _worldArt = WorldArt(
      art[0],
      art[1],
      art[2],
      bark: chapter.isValley ? null : art[3],
      forest: chapter.isForest,
      kitchen: chapter.isKitchen,
    );
    _terrain = _worldArt.bakeTerrain(_openingPlatforms, _landmark, _bricks);
    _characters = await images.load('personajes.png');
    _adventureArt = AdventureArt(
      await images.load('aventura.png'),
      chef: chapter.isKitchen ? await images.load('chef.png') : null,
    );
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
    if (playerPaused.value || chapterComplete || hud.value.lives == 0) return;
    _jumpHeld = true;
    _jumpBuffer = .12;
  }

  void setCrouch(bool pressed) => crouch = pressed;

  void releaseJump() => _jumpHeld = false;

  void togglePause() {
    if (chapterComplete || hud.value.lives == 0) return;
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
    for (final chunk in _chunks) {
      chunk.picture?.dispose();
    }
    _chunks.clear();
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
    chapterComplete = fragmentRecovered = false;
    _rescueSoundPlayed = false;
    _stepDistance = 0;
    onTrack?.call(GameTrack.level(chapter.fragmentNumber));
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
    if (playerPaused.value || orientationBlocked) return;
    super.update(dt);
    if (chapterComplete) {
      _chicken.update(CharacterClip.celebrate, dt);
      _followCamera(dt);
      if (_chicken.elapsed >= .55 || reducedMotion) showResult.value = true;
      return;
    }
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
    while (_accumulator + 1e-10 >= _fixedStep &&
        hud.value.lives > 0 &&
        !chapterComplete) {
      _accumulator -= _fixedStep;
      _step(_fixedStep);
    }
    _publishRun();
    if (_record >= _submittedRecord + 12 || hud.value.lives == 0) flushRecord();
  }

  void _publishRun() {
    final meters = ((_furthest - _startX) / _pixelsPerMeter).floor();
    _record = math.max(_record, meters);

    run.value = (
      meters: meters,
      record: _record,
      difficulty: chapter.fragmentNumber,
      theme: chapter.isValley ? CourseTheme.golden : CourseTheme.emerald,
      newRecord: meters > _recordAtStart,
    );
    progress.value = (100 * (_furthest - _startX) / (finishX - _startX))
        .floor()
        .clamp(0, 100);
  }

  void flushRecord() {
    if (!savesCampaignProgress || _record <= _submittedRecord) return;
    _submittedRecord = _record;
    unawaited(_recordStore.save(_record));
  }

  void _syncChunks() {
    final ahead =
        math.max(_furthest, _cameraX + sceneWidth) + SegmentPlan.width * 2;
    while (_nextChunk <= _exitIndex &&
        _openingWidth + _nextChunk * SegmentPlan.width < ahead) {
      final index = _nextChunk++;
      final start = _openingWidth + index * SegmentPlan.width;
      final plan = index < _bossIndex
          ? chapter.segments[index]
          : index == _bossIndex
          ? chapter.arena
          : _exitPlan;
      final boss = index == _bossIndex
          ? ArenaBoss(
              chapter.world,
              start,
              chapter.fragmentNumber,
              isChef: chapter.isKitchen,
            )
          : null;
      if (boss != null) _pendingArena = boss;
      final puzzleKind = plan.puzzleKind;
      _chunks.add(
        _CourseChunk(
          index,
          plan,
          chapter.world,
          start,
          puzzle: puzzleKind == null
              ? null
              : SegmentPuzzle(puzzleKind, start, switchPad: plan.switchPad),
          boss: boss,
          recovery: plan.sectionTitle != null && index < _bossIndex,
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
  Iterable<Rect> get debugTunnelRoofs =>
      _chunks.expand((chunk) => chunk.tunnelRoofs);
  @visibleForTesting
  Offset get debugVelocity => Offset(_vx, _vy);
  @visibleForTesting
  Iterable<Rect> get debugSolids => _solids;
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
  Iterable<Rect> get debugRisingTrapHazards => _chunks
      .expand((chunk) => chunk.risingTraps)
      .where((trap) => trap.activeAt(_worldTime))
      .map((trap) => trap.rect);
  @visibleForTesting
  Iterable<Rect> get debugRisingTrapWarnings => _chunks
      .expand((chunk) => chunk.risingTraps)
      .where((trap) => trap.warningAt(_worldTime))
      .map((trap) => trap.rect);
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
  void debugPlacePlayer(Offset feet, {bool grounded = true}) {
    _x = feet.dx - _playerWidth / 2;
    _y = feet.dy - _playerHeight;
    _vx = _vy = 0;
    _grounded = grounded;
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

  void debugStartAtLevelOneSegment(int segmentIndex) =>
      debugStartAtSegment(segmentIndex);

  void debugStartAtSegmentWithoutSaving(int segmentIndex) {
    _startedAtDebugSegment = true;
    debugStartAtSegment(segmentIndex);
  }

  void debugStartAtSegment(int segmentIndex) {
    if (segmentIndex < 0 || segmentIndex > _bossIndex) {
      throw RangeError.range(segmentIndex, 0, _bossIndex);
    }
    restart();
    final start = _openingWidth + segmentIndex * SegmentPlan.width;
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

  void _updateCrouch() {
    final wantsCrouch =
        crouch ||
        keys.contains(LogicalKeyboardKey.arrowDown) ||
        keys.contains(LogicalKeyboardKey.keyS);
    if (!_grounded) return;
    final heightDifference =
        _standingPlayerHeight - PlayerKinematics.crouchedHeight;
    if (wantsCrouch && !_isCrouched) {
      onSound?.call(GameSound.crouch);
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
    if (wasHurt && _hurtTimer == 0 && _respawnAfterHurt) {
      _respawn();
      return;
    }
    _advanceMovingPlatforms(_worldTime);
    _updateCrouch();
    final previousPlayer = _player;
    final previousBottom = previousPlayer.bottom;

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
      onSound?.call(GameSound.jump);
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
      _updateAdventure(chunk, dt, previousPlayer, descending && !wasHurt);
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
      if (chapter.isKitchen && fragmentRecovered) {
        for (final cannon in chunk.cannons) {
          cannon.projectiles.clear();
        }
      } else {
        chunk.updateCannons(dt, onSound == null ? null : _projectileSound);
      }
      for (final cannon in chunk.cannons) {
        _resolveProjectiles(cannon.projectiles);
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
    for (final chunk in _chunks) {
      if (chunk.checkpoint != null) _checkCheckpoint(chunk.checkpoint!);
    }

    for (final enemy in _enemies) {
      final previousTop = enemy.hitbox.top;
      enemy.update(
        dt,
        target: _player,
        onShot: onSound == null ? null : _projectileSound,
      );
      _resolveProjectiles(enemy.projectiles);
      if (enemy.defeated || !_player.overlaps(enemy.hitbox)) continue;
      if (descending &&
          previousBottom <= previousTop + 2 &&
          _player.bottom >= enemy.hitbox.top &&
          !wasHurt) {
        enemy.defeat();
        onSound?.call(GameSound.enemyDefeat);
        _award(200);
        _y = enemy.hitbox.top - _playerHeight;
        _vy = -238;
        _grounded = _variableJump = false;
        _coyote = 0;
      } else if (_immunity == 0 && _activePower != PowerUp.legendary) {
        _takeDamage(enemy.hitbox.center.dx);
      }
    }

    if (chapter.isKitchen &&
        fragmentRecovered &&
        !_rescueSoundPlayed &&
        _x >= _openingWidth + _exitIndex * SegmentPlan.width) {
      _rescueSoundPlayed = true;
      onSound?.call(GameSound.rescue);
    }

    if (fragmentRecovered &&
        hud.value.lives > 0 &&
        _grounded &&
        _x >= finishX) {
      chapterComplete = true;
      onSound?.call(GameSound.complete);
      clearInput();
      _vx = _vy = 0;
      _facingRight = true;
      _chicken.reset(CharacterClip.celebrate);
      if (savesCampaignProgress) {
        progressSave = const CampaignProgress().completeChapter(
          chapter.fragmentNumber,
          (score: hud.value.score, seconds: elapsedSeconds),
        );
      }
      return;
    }

    if (onSound != null && _grounded && !wasHurt) {
      if (!wasGrounded) {
        _stepDistance = 0;
        onSound?.call(GameSound.land);
      } else {
        _stepDistance += (_x - previousX).abs();
        if (_stepDistance >= 18) {
          _stepDistance -= 18;
          onSound?.call(GameSound.step);
        }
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
    Rect previousPlayer,
    bool descending,
  ) {
    final puzzle = chunk.puzzle;
    final wasOpen = puzzle?.opened ?? false;
    final prize = puzzle?.update(_player, dt);
    if (!wasOpen && puzzle?.opened == true) onSound?.call(GameSound.door);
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
    final previousBody = boss.body;
    final wasActive = boss.active;
    final hazardsBefore = onSound == null ? 0 : boss.hazards.length;
    boss.update(dt, _player);
    if (boss.active && !wasActive) {
      onTrack?.call(GameTrack.boss(chapter.fragmentNumber));
    }
    if (onSound != null && boss.hazards.length > hazardsBefore) {
      onSound?.call(GameSound.projectile);
    }
    final body = boss.body;
    if (boss.active && boss.checkpoint > _checkpoint) {
      _checkpoint = boss.checkpoint;
    }
    if (boss.stomp(_player, previousPlayer.bottom, descending)) {
      _bounceFromBoss(math.min(body.top, boss.body.top));
      if (boss.cleared) {
        fragmentRecovered = true;
        onSound?.call(GameSound.bossDefeat);
        onSound?.call(GameSound.fragment);
        onSound?.call(GameSound.door);
        _award(500, sauce: true, life: true, pickupSound: false);
        _checkpoint = chunk.end - 15;
      } else {
        onSound?.call(GameSound.bossHit);
      }
    } else {
      if (boss.active &&
          boss.landsOnBody(_player, previousPlayer.bottom, descending)) {
        _bounceFromBoss(body.top);
        _vx = _player.center.dx < body.center.dx ? -110 : 110;
      } else if (boss.active && body.overlaps(_player)) {
        _separateFromBoss(body, previousBody, previousPlayer);
        if (_immunity == 0 && _activePower != PowerUp.legendary) {
          _takeDamage(body.center.dx, respawn: false);
        }
      }
      if (_immunity == 0 &&
          _activePower != PowerUp.legendary &&
          boss.hazards.any(_player.overlaps)) {
        _takeDamage(body.center.dx);
      }
    }
  }

  void _bounceFromBoss(double top) {
    _y = top - _playerHeight;
    _vy = -238;
    _grounded = _variableJump = false;
    _coyote = 0;
  }

  void _separateFromBoss(Rect body, Rect previousBody, Rect previousPlayer) {
    final player = _player;
    final left = Offset(body.left - player.right, 0);
    final right = Offset(body.right - player.left, 0);
    final up = Offset(0, body.top - player.bottom);
    final down = Offset(0, body.bottom - player.top);
    final fromLeft = previousPlayer.center.dx < previousBody.center.dx;
    final exits = [
      if (previousPlayer.bottom <= previousBody.top) up,
      if (previousPlayer.top >= previousBody.bottom) down,
      fromLeft ? left : right,
      fromLeft ? right : left,
      up,
      down,
    ];
    final solids = _solids.toList();
    bool fits(Offset offset) {
      final target = player.shift(offset);
      return target.left >= _leftLimit &&
          target.right <= _chapterEnd &&
          !solids.any(target.overlaps);
    }

    // Prefer a clear path, even when a moving boss closes the incoming side.
    final offset = exits
        .where(fits)
        .firstWhere(
          (offset) => !solids.any(
            player.expandToInclude(player.shift(offset)).overlaps,
          ),
          orElse: () => exits.where(fits).firstOrNull ?? Offset.zero,
        );
    _x += offset.dx;
    _y += offset.dy;
    if (offset.dx != 0) _vx = 0;
    if (offset.dy != 0) {
      _vy = 0;
      _grounded = false;
    }
  }

  void _resolveProjectiles(List<_CourseProjectile> projectiles) {
    projectiles.removeWhere((shot) {
      if (_solids.any((solid) => solid.contains(shot.position))) return true;
      if (shot.rect.overlaps(_player) &&
          _immunity == 0 &&
          _activePower != PowerUp.legendary) {
        _takeDamage(shot.position.dx);
        return true;
      }
      return false;
    });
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
      final puzzle = chunk.puzzle;
      if (puzzle == null) continue;
      final wasOpen = puzzle.opened;
      puzzle.push(before, dx);
      if (!wasOpen && puzzle.opened) {
        onSound?.call(GameSound.switchOn);
        onSound?.call(GameSound.door);
      }
    }
    var target = (_x + dx).clamp(_leftLimit, _chapterEnd - _playerWidth);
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
        final puzzle = chunk.puzzle;
        if (puzzle == null) continue;
        final wasOpen = puzzle.opened;
        final step = puzzle.sequenceStep;
        final timer = puzzle.timer;
        puzzle.bump(contact, _player);
        if ((!wasOpen && puzzle.opened) ||
            step != puzzle.sequenceStep ||
            puzzle.timer > timer) {
          onSound?.call(GameSound.switchOn);
        }
        if (!wasOpen && puzzle.opened) onSound?.call(GameSound.door);
      }
      for (final block in _blocks) {
        if (block.rect == contact && !block.used) {
          block.used = true;
          onSound?.call(GameSound.block);
        }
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

  void _award(
    int points, {
    bool sauce = false,
    bool life = false,
    bool pickupSound = true,
  }) {
    if (pickupSound && (sauce || life)) {
      onSound?.call(life ? GameSound.heart : GameSound.sauce);
    }
    final state = hud.value;
    hud.value = (
      score: state.score + points,
      sauces: state.sauces + (sauce ? 1 : 0),
      lives: life ? math.min(startingLives, state.lives + 1) : state.lives,
    );
  }

  void _takeDamage(double enemyX, {bool respawn = true}) {
    final state = hud.value;
    final lives = state.lives - 1;
    onSound?.call(GameSound.damage);
    if (lives == 0) onTrack?.call(GameTrack.gameOver);
    _immunity = 1.65;
    _hurtTimer = .32;
    _respawnAfterHurt = respawn;
    _jumpBuffer = _coyote = 0;
    _variableJump = false;
    _vx = _player.center.dx < enemyX ? -110 : 110;
    _vy = -115;
    _grounded = false;
    hud.value = (score: state.score, sauces: state.sauces, lives: lives);
  }

  void _respawn() {
    onTrack?.call(GameTrack.level(chapter.fragmentNumber));
    _stepDistance = 0;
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
    var targetX = (_x - 145 + lookAhead).clamp(
      _leftLimit,
      math.max(_leftLimit, _chapterEnd - sceneWidth),
    );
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
    _worldArt.drawBackdrop(
      canvas,
      viewport,
      cameraX,
      visualTime,
      CourseClimate.at(0),
      light: chapter.isValley ? null : chapter.backdropLight,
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
        final active = trap.activeAt(_worldTime);
        final warning = trap.warningAt(_worldTime);
        if (trap.plan.overhead) {
          _worldArt.drawPress(
            canvas,
            trap.rect,
            active: active,
            warning: warning,
          );
        } else if (active || warning) {
          _worldArt.drawRisingTrap(canvas, trap.rect, warning: warning);
        }
      }
      for (final x in chunk.plan.cages) {
        final dx = chunk.start + x;
        final cageFloor = chunk.plan.tunnelRoofs.isEmpty ? _floor : 106.0;
        _worldArt.drawCage(canvas, dx, cageFloor, open: fragmentRecovered);
        if (!fragmentRecovered || chunk.index == _exitIndex) {
          canvas.drawImageRect(
            _characters,
            Rect.fromLTWH(
              48.0 * (reducedMotion ? 0 : (visualTime * 5 + x).floor() % 4),
              0,
              48,
              48,
            ),
            Rect.fromLTWH(
              dx + (fragmentRecovered ? 17 : -15),
              cageFloor - 32,
              30,
              32,
            ),
            _pixelPaint,
          );
          if (!fragmentRecovered) _worldArt.drawCageBars(canvas, dx, cageFloor);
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
      if (chunk.plan.sectionTitle case final title?) {
        _adventureArt.sign(
          canvas,
          title,
          chunk.start + 24,
          68,
          chunk.world.tint,
        );
      }
      if (chunk.plan.routeLabel case final label? when chunk.puzzle == null) {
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
      _worldArt.drawCheckpoint(
        canvas,
        _firstCheckpoint,
        _floor,
        active: _checkpoint >= _firstCheckpoint,
      );
    }

    if (cameraX + sceneWidth > finishX - 55) {
      _worldArt.drawMilestone(
        canvas,
        finishX + 8,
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
        case 'vine':
          final stem = const Color(0xff4f7a34);
          pixelRect(canvas, decor.x, decor.y, 2, 66, stem);
          for (var i = 0; i < 5; i++) {
            final ly = decor.y + 8.0 + i * 12;
            final side = i.isEven ? 1 : -1;
            pixelRect(
              canvas,
              decor.x + (side > 0 ? 2 : -4),
              ly,
              4,
              3,
              const Color(0xff71a24a),
            );
          }
        case 'fern':
          const fern = Color(0xff5c8f3e);
          const fernLight = Color(0xff7fb257);
          for (final (dx, dy, height) in [
            (-9.0, -8.0, 10.0),
            (-4.0, -13.0, 14.0),
            (1.0, -15.0, 15.0),
            (6.0, -11.0, 12.0),
            (10.0, -6.0, 8.0),
          ]) {
            pixelRect(canvas, decor.x + dx, decor.y + dy, 3, height, fern);
            pixelRect(
              canvas,
              decor.x + dx + 1,
              decor.y + dy + 2,
              1,
              height - 4,
              fernLight,
            );
          }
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

  void update(double dt, {Rect? target, ValueChanged<Offset>? onShot}) {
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
      x = (x + direction * speed * dt).clamp(start, end);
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
            onShot?.call(rect.center);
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
    plan.overhead ? 35 : SegmentPlan.floor - plan.height,
    plan.width,
    plan.overhead ? SegmentPlan.floor - 35 : plan.height,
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

  void update(double dt, ValueChanged<Offset>? onShot) {
    timer -= dt;
    if (timer <= 0) {
      final muzzle = Offset(rect.center.dx + plan.direction * 12, plan.laneY);
      onShot?.call(muzzle);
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
    this.world,
    this.start, {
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
      if (plan.flyer case final flyer?)
        _Enemy(
          start + flyer.left,
          start + flyer.right,
          flyer.floor,
          food: FoodEnemy.bat,
        ),
      for (final (slot, enemy) in plan.enemies.indexed)
        _Enemy(
          start + enemy.left,
          start + enemy.right,
          enemy.floor,
          food: _food(index + slot),
        ),
      for (final shooter in plan.shooters)
        _Enemy(
          start + shooter.x,
          start + shooter.x,
          shooter.floor,
          food: shooter.enemy,
          shooter: shooter,
        ),
    ];
  }

  final int index;
  final SegmentPlan plan;
  final AdventureWorld world;
  final double start;
  final SegmentPuzzle? puzzle;
  final ArenaBoss? boss;
  final bool recovery;
  bool recovered = false;
  Rect get recoveryItem => Rect.fromLTWH(start + 40, 163, 16, 19);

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

  void updateCannons(double dt, ValueChanged<Offset>? onShot) {
    for (final cannon in cannons) {
      cannon.update(dt, onShot);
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
