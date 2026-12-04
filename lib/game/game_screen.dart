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
import 'retro_game_hud.dart';

/// Resultado con el que [GameScreen] cierra para que el menú decida el flujo.
enum GameExit { menu, completed, nextChapter, ending }

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.chapter = GameChapter.valley,
    this.practice = false,
    this.onFinalRun,
  });

  final GameChapter chapter;
  final bool practice;
  final ValueChanged<ChapterStats>? onFinalRun;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final _game = CravGame(
    chapter: widget.chapter,
    saveProgress: !widget.practice,
  );
  bool _showControls = false;

  bool _leaving = false;

  @override
  void initState() {
    super.initState();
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
    setState(() => _showControls = false);
    _game.restart();
  }

  void _pauseToggle() {
    if (_showControls) setState(() => _showControls = false);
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
      if (event is KeyDownEvent) _pauseToggle();
      return KeyEventResult.handled;
    }
    if (_game.playerPaused.value ||
        _game.chapterComplete ||
        _game.hud.value.lives == 0) {
      return KeyEventResult.ignored;
    }
    if (_jumpKeys.contains(key)) {
      if (event is KeyDownEvent && !_game.keys.any(_jumpKeys.contains)) {
        _game.jump();
      }
      if (event is KeyDownEvent) _game.keys.add(key);
      if (event is KeyUpEvent) {
        _game.keys.remove(key);
        if (!_game.keys.any(_jumpKeys.contains)) _game.releaseJump();
      }
    } else if (_movementKeys.contains(key)) {
      if (event is KeyUpEvent) {
        _game.keys.remove(key);
      } else {
        _game.keys.add(key);
      }
    } else if (_crouchKeys.contains(key)) {
      if (event is KeyUpEvent) {
        _game.keys.remove(key);
      } else {
        _game.keys.add(key);
      }
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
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
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      onFocusChange: (focused) {
        if (!focused) _game.clearInput();
      },
      child: Scaffold(
        backgroundColor: const Color(0xff24130f),
        appBar: AppBar(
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
                final frameWidth = math.min(
                  constraints.maxWidth - 24,
                  math.max(0.0, constraints.maxHeight - 190) * ratio,
                );
                return Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    child: SizedBox(
                      width: math.min(
                        constraints.maxWidth - 24,
                        math.max(290.0, frameWidth),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RetroGameHud(game: _game),
                          const SizedBox(height: 5),
                          _GameFrame(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                GameWidget(
                                  game: _game,
                                  autofocus: false,
                                  loadingBuilder: (_) => const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xffffd181),
                                    ),
                                  ),
                                ),
                                ValueListenableBuilder<bool>(
                                  valueListenable: _game.playerPaused,
                                  builder: (context, paused, _) => !paused
                                      ? const SizedBox.shrink()
                                      : _GameOverlay(
                                          title: _showControls
                                              ? 'CONTROLES'
                                              : 'PAUSA',
                                          details: _showControls
                                              ? const CampaignControls(
                                                  compact: true,
                                                )
                                              : null,
                                          buttons: _showControls
                                              ? [
                                                  CampaignButton(
                                                    'VOLVER',
                                                    () => setState(
                                                      () =>
                                                          _showControls = false,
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
                                                  CampaignButton(
                                                    'REINICIAR',
                                                    _retry,
                                                    compact: true,
                                                  ),
                                                  CampaignButton(
                                                    'CONTROLES',
                                                    () => setState(
                                                      () =>
                                                          _showControls = true,
                                                    ),
                                                    compact: true,
                                                  ),
                                                  CampaignButton(
                                                    'MENÚ',
                                                    _menu,
                                                    compact: true,
                                                  ),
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
                                      title: complete
                                          ? 'CAPÍTULO COMPLETADO'
                                          : 'FIN DE LA PARTIDA',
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
                                        if (complete &&
                                            !chapter.isKitchen &&
                                            _game.savesCampaignProgress)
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
                                          complete &&
                                                  chapter.isKitchen &&
                                                  widget.onFinalRun != null
                                              ? 'VER DESENLACE'
                                              : complete
                                              ? 'CONTINUAR'
                                              : 'MENÚ',
                                          complete &&
                                                  chapter.isKitchen &&
                                                  widget.onFinalRun != null
                                              ? _showEnding
                                              : _menu,
                                          compact: true,
                                          selected:
                                              complete && !chapter.isValley,
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              _Control(
                                'Izquierda',
                                Icons.arrow_back,
                                (down) => _game.left =
                                    down && !_game.playerPaused.value,
                              ),
                              const SizedBox(width: 10),
                              _Control(
                                'Derecha',
                                Icons.arrow_forward,
                                (down) => _game.right =
                                    down && !_game.playerPaused.value,
                              ),
                              const Spacer(),
                              _Control(
                                'Agacharse',
                                Icons.south,
                                _game.setCrouch,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: _Control('Saltar', Icons.arrow_upward, (
                                  down,
                                ) {
                                  if (down) {
                                    _game.jump();
                                  } else {
                                    _game.releaseJump();
                                  }
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            '←/→ o A/D moverse · ↓ o S agacharse · Espacio/↑/W saltar',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xffd9b38c),
                              fontFamily: 'monospace',
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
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

class _Control extends StatelessWidget {
  const _Control(this.label, this.icon, this.onHold);

  final String label;
  final IconData icon;
  final ValueChanged<bool> onHold;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Listener(
          onPointerDown: (_) => onHold(true),
          onPointerUp: (_) => onHold(false),
          onPointerCancel: (_) => onHold(false),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xff4a2418),
              border: Border.all(color: const Color(0xffc98a4a), width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0xff120907), offset: Offset(0, 3)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: const Color(0xffffe0a0)),
                if (label == 'Saltar') ...[
                  const SizedBox(width: 6),
                  const Flexible(
                    child: Text(
                      'Saltar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xffffe0a0),
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
