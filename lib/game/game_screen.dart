import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';
import 'adventure.dart';
import 'crav_game.dart';
import 'endless_course.dart';
import 'retro_game_hud.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _game = CravGame();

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
      if (event is KeyDownEvent) _game.togglePause();
      return KeyEventResult.handled;
    }
    if (_game.playerPaused.value) return KeyEventResult.ignored;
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
                onSelected: (selection) {
                  if (selection >= 1000) {
                    _game.debugStartAtLevelOneSegment(selection - 1000);
                  } else if (selection < 0) {
                    _game.debugStartAtTemplate(-selection - 1);
                  } else {
                    _game.debugStartAt(
                      selection ~/ 10 + 1,
                      phase: selection % 10,
                    );
                  }
                },
                itemBuilder: (context) => [
                  for (var i = 0; i < AdventureWorld.values.length; i++)
                    for (var phase = 0; phase <= 6; phase++)
                      PopupMenuItem(
                        value: i * 10 + phase,
                        child: Text(
                          '${AdventureWorld.values[i].label} · ${switch (phase) {
                            0 => 'segmento base',
                            1 => 'recorrido firma',
                            2 => 'combinación',
                            3 => 'puzzle',
                            4 => 'puzzle temporizado',
                            5 => 'recuperación',
                            _ => 'jefe ${AdventureWorld.values[i].bossName}',
                          }}',
                        ),
                      ),
                  for (var i = 0; i < SegmentPlan.levelOne.length; i++)
                    PopupMenuItem(
                      value: 1000 + i,
                      child: Text(
                        'Valle · ${i + 1}: ${SegmentPlan.levelOne[i].sectionTitle ?? SegmentPlan.levelOne[i].routeLabel ?? SegmentPlan.levelOne[i].kind.name}',
                      ),
                    ),
                  PopupMenuItem(
                    value: 1000 + SegmentPlan.levelOne.length,
                    child: const Text('Valle · Jefe Rey Hamburguesa'),
                  ),
                  for (var i = 0; i < SegmentPlan.catalog.length; i++)
                    PopupMenuItem(
                      value: -i - 1,
                      child: Text(
                        'Plantilla ${SegmentPlan.catalog[i].kind.name} ${i + 1}',
                      ),
                    ),
                ],
              ),
          ],
          title: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: CravColors.beige),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, size: 19),
            label: const Text('Volver al inicio'),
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
                                  builder: (context, paused, _) => paused
                                      ? const ColoredBox(
                                          color: Color(0x9e21130e),
                                          child: Center(
                                            child: RetroPauseLabel(),
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                                ValueListenableBuilder<bool>(
                                  valueListenable: _game.showResult,
                                  builder: (context, showResult, _) {
                                    if (!showResult) {
                                      return const SizedBox.shrink();
                                    }
                                    return _GameOverlay(
                                      run: _game.run.value,
                                      hud: _game.hud.value,
                                      onRestart: _game.restart,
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
                              _Control('Saltar', Icons.arrow_upward, (down) {
                                if (down) {
                                  _game.jump();
                                } else {
                                  _game.releaseJump();
                                }
                              }),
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
    required this.hud,
    required this.run,
    required this.onRestart,
  });

  final GameHud hud;
  final RunStats run;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xe624130f),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            margin: const EdgeInsets.all(6),
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 5),
            decoration: BoxDecoration(
              color: const Color(0xff3a1e16),
              border: Border.all(color: const Color(0xffc98a4a), width: 3),
              boxShadow: const [
                BoxShadow(color: Color(0xaa000000), offset: Offset(0, 4)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'FIN DE LA PARTIDA',
                  textAlign: TextAlign.center,
                  style: CravTextStyles.display.copyWith(
                    color: CravColors.beige,
                    fontSize: 26,
                  ),
                ),
                Text(
                  '${run.meters} m  ·  ${hud.score} puntos  ·  ${hud.sauces} salsas',
                  style: const TextStyle(color: CravColors.beige, fontSize: 12),
                ),
                Text(
                  '${run.newRecord ? '¡NUEVO RÉCORD!' : 'Récord'}  ${run.record} m',
                  style: const TextStyle(
                    color: Color(0xffffd181),
                    fontSize: 12,
                  ),
                ),
                FilledButton(
                  onPressed: onRestart,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xffd33b30),
                    foregroundColor: CravColors.beige,
                    shape: const RoundedRectangleBorder(),
                  ),
                  child: const Text('VOLVER A JUGAR'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
            padding: const EdgeInsets.symmetric(horizontal: 15),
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
                  const Text(
                    'Saltar',
                    style: TextStyle(
                      color: Color(0xffffe0a0),
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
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
