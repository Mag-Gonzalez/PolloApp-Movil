import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';
import 'campaign_ui.dart';
import 'crav_game.dart';
import 'campaign_progress.dart';
import 'game_chapter.dart';
import 'game_audio.dart';
import 'game_audio_cues.dart';
import 'game_audio_settings.dart';
import 'retro_game_hud.dart';
import 'touch_controls.dart';
import 'touch_device_stub.dart'
    if (dart.library.js_interop) 'touch_device_browser.dart';

/// Resultado con el que [GameScreen] cierra para que el menú decida el flujo.
enum GameExit { menu, completed, nextChapter, ending }

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.chapter = GameChapter.valley,
    this.practice = false,
    this.audio,
    this.onFinalRun,
  });

  final GameChapter chapter;
  final bool practice;
  final GameAudio? audio;
  final ValueChanged<ChapterStats>? onFinalRun;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final _game = CravGame(
    chapter: widget.chapter,
    saveProgress: !widget.practice,
    onTrack: widget.audio == null
        ? null
        : (track) {
            if (!_leaving) widget.audio?.scene(track);
          },
    onSound: widget.audio == null ? null : _gameSound,
  );

  GameTrack get _levelTrack => GameTrack.level(widget.chapter.fragmentNumber);

  void _gameSound(GameSound sound) {
    if (_leaving) return;
    final audio = widget.audio;
    if (sound == GameSound.bossDefeat) {
      audio?.bossClear(_levelTrack);
    } else {
      audio?.effect(sound);
    }
  }

  void _onPauseChanged() {
    widget.audio?.suspend(_rotate || _game.playerPaused.value);
    widget.audio?.effect(GameSound.pause, interface: true);
  }

  late final _controlAvailability = Listenable.merge([
    _game.hud,
    _game.playerPaused,
    _game.showResult,
  ]);
  bool _showControls = false;
  bool _showAudio = false;

  bool _leaving = false;
  bool _touch = false;
  bool _rotate = false;
  final _pointers = <int, TouchAction>{};

  bool get _canControl =>
      !_rotate &&
      !_leaving &&
      !_game.playerPaused.value &&
      !_game.showResult.value &&
      !_game.chapterComplete &&
      _game.hud.value.lives > 0;

  bool get _jumpHeld =>
      _game.keys.any(_jumpKeys.contains) ||
      _pointers.containsValue(TouchAction.jump);

  void _clearInput() {
    _game.clearInput();
    if (_pointers.isNotEmpty) setState(_pointers.clear);
  }

  void _inputAvailabilityChanged() {
    if (!_canControl) _clearInput();
  }

  void _hold(TouchAction action, int pointer) {
    if (!_canControl) return;
    final wasJumping = _jumpHeld;
    setState(() => _pointers[pointer] = action);
    _syncTouch(wasJumping);
  }

  void _release(int pointer) {
    if (!_pointers.containsKey(pointer)) return;
    if (!_canControl) {
      _clearInput();
      return;
    }
    final wasJumping = _jumpHeld;
    setState(() => _pointers.remove(pointer));
    _syncTouch(wasJumping);
  }

  void _syncTouch(bool wasJumping) {
    _game.left = _pointers.containsValue(TouchAction.left);
    _game.right = _pointers.containsValue(TouchAction.right);
    _game.setCrouch(_pointers.containsValue(TouchAction.crouch));
    if (!wasJumping && _jumpHeld) _game.jump();
    if (wasJumping && !_jumpHeld) _game.releaseJump();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _touch =
        isCoarseBrowserPointer ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final rotates =
        _touch && (kIsWeb || defaultTargetPlatform == TargetPlatform.android);
    _rotate =
        rotates && MediaQuery.orientationOf(context) == Orientation.portrait;
    _game.orientationBlocked = _rotate;
    if (_rotate) _clearInput();
    if (!_leaving) widget.audio?.suspend(_rotate || _game.playerPaused.value);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _clearInput();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.audio?.scene(_levelTrack);
    _game.playerPaused.addListener(_onPauseChanged);
    _game.playerPaused.addListener(_inputAvailabilityChanged);
    _game.hud.addListener(_inputAvailabilityChanged);
    _game.showResult.addListener(_inputAvailabilityChanged);
    _game.showResult.addListener(_showEnding);
  }

  void _showEnding() {
    if (!_game.showResult.value ||
        !_game.chapterComplete ||
        !widget.chapter.isKitchen ||
        widget.onFinalRun == null) {
      return;
    }
    widget.onFinalRun!((
      score: _game.hud.value.score,
      seconds: _game.elapsedSeconds,
    ));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _leave(GameExit.ending);
    });
  }

  Future<void> _leave(GameExit exit) async {
    if (_leaving) return;
    _leaving = true;
    widget.audio?.endScene();
    _clearInput();
    await _game.progressSave;
    if (mounted) Navigator.of(context).pop(exit);
  }

  void _menu() => _leave(
    _game.chapterComplete && _game.savesCampaignProgress
        ? GameExit.completed
        : GameExit.menu,
  );

  void _nextChapter() => _leave(GameExit.nextChapter);

  void _retry() {
    _clearInput();
    setState(() => _showControls = _showAudio = false);
    widget.audio?.endScene();
    _game.restart();
  }

  void _pauseToggle() {
    if (_rotate || _leaving) return;
    if (_showAudio || _showControls) {
      setState(() => _showControls = _showAudio = false);
    }
    _game.togglePause();
  }

  static final _jumpKeys = {
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.keyW,
  };
  static final _movementKeys = {
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.keyA,
    LogicalKeyboardKey.keyD,
  };
  static final _crouchKeys = {
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.keyS,
  };

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape) {
      if (event is KeyDownEvent) {
        widget.audio?.retryPlayback();
        if (_showAudio && key == LogicalKeyboardKey.escape) {
          setState(() => _showAudio = false);
        } else {
          _pauseToggle();
        }
      }
      return KeyEventResult.handled;
    }
    if (!_canControl ||
        !(_jumpKeys.contains(key) ||
            _movementKeys.contains(key) ||
            _crouchKeys.contains(key))) {
      return KeyEventResult.ignored;
    }
    final wasJumping = _jumpHeld;
    if (event is KeyDownEvent) _game.keys.add(key);
    if (event is KeyUpEvent) _game.keys.remove(key);
    if (!wasJumping && _jumpHeld) _game.jump();
    if (wasJumping && !_jumpHeld) _game.releaseJump();
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _game.playerPaused.removeListener(_inputAvailabilityChanged);
    _game.playerPaused.removeListener(_onPauseChanged);
    _game.hud.removeListener(_inputAvailabilityChanged);
    _game.showResult.removeListener(_inputAvailabilityChanged);
    _game.flushRecord();
    _game.run.dispose();
    _game.hud.dispose();
    _game.showResult.removeListener(_showEnding);
    _game.showResult.dispose();
    _game.progress.dispose();
    _game.activePower.dispose();
    _game.playerPaused.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _game.reducedMotion = MediaQuery.disableAnimationsOf(context);
    return GameAudioScope(
      audio: widget.audio,
      child: PopScope<GameExit>(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) {
            _leaving = true;
            widget.audio?.endScene();
          }
        },
        child: Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          onFocusChange: (focused) {
            if (!focused) _clearInput();
          },
          child: Scaffold(
            backgroundColor: const Color(0xff24130f),
            appBar: AppBar(
              toolbarHeight: _touch ? 44 : null,
              backgroundColor: const Color(0xff24130f),
              foregroundColor: CravColors.beige,
              automaticallyImplyLeading: false,
              actions: [
                if (kDebugMode)
                  PopupMenuButton<int>(
                    tooltip: 'Modo de desarrollo',
                    icon: const Icon(Icons.bug_report_outlined),
                    onSelected: _game.debugStartAtSegmentWithoutSaving,
                    itemBuilder: (context) => [
                      for (var i = 0; i < widget.chapter.segments.length; i++)
                        PopupMenuItem(
                          value: i,
                          child: Text(
                            '${widget.chapter.numeral} · ${i + 1}: ${widget.chapter.segments[i].sectionTitle ?? widget.chapter.segments[i].routeLabel ?? widget.chapter.segments[i].kind.name}',
                          ),
                        ),
                      PopupMenuItem(
                        value: widget.chapter.bossIndex,
                        child: Text(
                          '${widget.chapter.numeral} · ${widget.chapter.isKitchen ? 'Chef del Caos' : widget.chapter.world.bossName}',
                        ),
                      ),
                    ],
                  ),
              ],
              title: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: CravColors.beige),
                onPressed: _menu,
                icon: const Icon(Icons.arrow_back, size: 19),
                label: const Text('Menú principal'),
              ),
            ),
            body: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xff2e1a13), Color(0xff190c09)],
                ),
              ),
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const ratio = CravGame.sceneWidth / CravGame.sceneHeight;
                    final width = constraints.maxWidth - 16;
                    final frameWidth = math.min(
                      width,
                      math.max(0.0, constraints.maxHeight - 86) * ratio + 8,
                    );
                    return IndexedStack(
                      alignment: Alignment.center,
                      sizing: StackFit.expand,
                      index: _rotate ? 1 : 0,
                      children: [
                        Center(
                          child: SingleChildScrollView(
                            physics: _touch
                                ? const NeverScrollableScrollPhysics()
                                : null,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: math.min(
                                    width,
                                    math.max(296.0, frameWidth),
                                  ),
                                  child: RetroGameHud(
                                    game: _game,
                                    showPause: !_touch,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                SizedBox(
                                  width: frameWidth,
                                  child: _GameFrame(child: _playfield()),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_rotate)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.screen_rotation,
                                    color: campaignCream,
                                    size: 40,
                                  ),
                                  SizedBox(height: 16),
                                  CampaignHeading(
                                    'GIRA EL DISPOSITIVO',
                                    scale: 2,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Usa la posición horizontal para jugar.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: campaignCream),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _playfield() => Stack(
    fit: StackFit.expand,
    children: [
      GameWidget(
        game: _game,
        autofocus: false,
        loadingBuilder: (_) => const Center(
          child: CircularProgressIndicator(color: Color(0xffffd181)),
        ),
      ),
      if (_touch && !_rotate)
        ListenableBuilder(
          listenable: _controlAvailability,
          builder: (context, _) => _canControl
              ? TouchControls(
                  held: _pointers.values.toSet(),
                  onHold: _hold,
                  onRelease: _release,
                  onPause: _pauseToggle,
                )
              : const SizedBox.shrink(),
        ),
      ValueListenableBuilder<bool>(
        valueListenable: _game.playerPaused,
        builder: (context, paused, _) => !paused
            ? const SizedBox.shrink()
            : _GameOverlay(
                title: _showAudio
                    ? 'AUDIO'
                    : (_showControls ? 'CONTROLES' : 'PAUSA'),
                details: _showAudio
                    ? GameAudioSettings(widget.audio!)
                    : _showControls
                    ? const CampaignControls(compact: true)
                    : null,
                buttons: _showControls || _showAudio
                    ? [
                        CampaignButton(
                          'VOLVER',
                          () => setState(
                            () => _showControls = _showAudio = false,
                          ),
                          compact: true,
                        ),
                      ]
                    : [
                        CampaignButton(
                          'CONTINUAR',
                          _pauseToggle,
                          compact: true,
                          selected: true,
                        ),
                        CampaignButton('REINICIAR', _retry, compact: true),
                        CampaignButton(
                          'CONTROLES',
                          () => setState(() => _showControls = true),
                          compact: true,
                        ),
                        if (widget.audio != null)
                          CampaignButton(
                            'AUDIO',
                            () => setState(() => _showAudio = true),
                            compact: true,
                          ),
                        CampaignButton('MENÚ', _menu, compact: true),
                      ],
              ),
      ),
      ValueListenableBuilder<bool>(
        valueListenable: _game.showResult,
        builder: (context, showResult, _) {
          if (!showResult) {
            return const SizedBox.shrink();
          }
          final hud = _game.hud.value;
          final complete = _game.chapterComplete;
          final chapter = widget.chapter;
          final seconds = _game.elapsedSeconds;
          final time =
              '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
          final summary =
              '${hud.score} puntos · ${hud.sauces} salsas · ${hud.lives} vidas · $time';
          final details = complete
              ? 'Fragmento ${chapter.fragmentRoman} de 3 recuperado\n'
                    '$summary\n\n'
                    '${chapter.continuation}'
              : '${chapter.hudLabel}\n$summary';
          return _GameOverlay(
            title: complete ? 'CAPÍTULO COMPLETADO' : 'FIN DE LA PARTIDA',
            details: Text(
              details,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: campaignCream,
                fontSize: 11,
                height: 1.35,
              ),
            ),
            buttons: [
              if (complete && !chapter.isKitchen && _game.savesCampaignProgress)
                CampaignButton(
                  'SIGUIENTE NIVEL',
                  _nextChapter,
                  compact: true,
                  selected: true,
                ),
              CampaignButton(
                complete ? 'REJUGAR' : 'REINTENTAR',
                _retry,
                compact: true,
              ),
              CampaignButton(
                complete && chapter.isKitchen && widget.onFinalRun != null
                    ? 'VER DESENLACE'
                    : complete
                    ? 'CONTINUAR'
                    : 'MENÚ',
                complete && chapter.isKitchen && widget.onFinalRun != null
                    ? _showEnding
                    : _menu,
                compact: true,
                selected: complete && !chapter.isValley,
              ),
            ],
          );
        },
      ),
    ],
  );
}

class _GameFrame extends StatelessWidget {
  const _GameFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const ratio = CravGame.sceneWidth / CravGame.sceneHeight;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xff2a1610),
        border: Border.all(color: const Color(0xff6b3a24), width: 4),
        boxShadow: const [
          BoxShadow(color: Color(0xaa000000), offset: Offset(0, 5)),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xffc98a4a), width: 1),
        ),
        child: AspectRatio(aspectRatio: ratio, child: child),
      ),
    );
  }
}

class _GameOverlay extends StatelessWidget {
  const _GameOverlay({
    required this.title,
    required this.buttons,
    this.details,
  });

  final String title;
  final Widget? details;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xc3211722),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            width: 260,
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            decoration: campaignBorder(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CampaignHeading(title, scale: 2),
                if (details case final details?) ...[
                  const SizedBox(height: 8),
                  details,
                ],
                const SizedBox(height: 7),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 5,
                  children: buttons,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
