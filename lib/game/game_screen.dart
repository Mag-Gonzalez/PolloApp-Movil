import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/crav_theme.dart';
import 'crav_game.dart';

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

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (_jumpKeys.contains(key)) {
      if (event is KeyDownEvent) _game.jump();
    } else if (_movementKeys.contains(key)) {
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
    _game.hud.dispose();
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
        backgroundColor: const Color(0xff2e1c21),
        appBar: AppBar(
          backgroundColor: const Color(0xff2e1c21),
          foregroundColor: CravColors.beige,
          automaticallyImplyLeading: false,
          title: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: CravColors.beige),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, size: 19),
            label: const Text('Volver al inicio'),
          ),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const ratio = CravGame.sceneWidth / CravGame.sceneHeight;
              final frameWidth = math.min(
                constraints.maxWidth - 24,
                math.max(0.0, constraints.maxHeight - 166) * ratio,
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
                        ValueListenableBuilder<GameHud>(
                          valueListenable: _game.hud,
                          builder: (context, state, _) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 18,
                              runSpacing: 4,
                              children: [
                                _Stat(
                                  'PUNTOS',
                                  state.score.toString().padLeft(4, '0'),
                                ),
                                _Stat('SALSAS', '${state.sauces}'),
                                _Stat('VIDAS', '${state.lives}'),
                              ],
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: const Color(0xffb66d47),
                              width: 3,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(3),
                            child: AspectRatio(
                              aspectRatio: ratio,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  GameWidget(
                                    game: _game,
                                    autofocus: false,
                                    loadingBuilder: (_) => const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                  ValueListenableBuilder<GameHud>(
                                    valueListenable: _game.hud,
                                    builder: (context, state, _) {
                                      if (!state.won && state.lives > 0) {
                                        return const SizedBox.shrink();
                                      }
                                      return ColoredBox(
                                        color: const Color(0xdd2e1c21),
                                        child: Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                state.won
                                                    ? '¡Meta alcanzada!'
                                                    : 'Fin de la partida',
                                                style: CravTextStyles.display
                                                    .copyWith(
                                                      color: CravColors.beige,
                                                      fontSize: 30,
                                                    ),
                                              ),
                                              FilledButton(
                                                onPressed: _game.restart,
                                                child: const Text(
                                                  'Volver a jugar',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _Control(
                              'Izquierda',
                              Icons.arrow_back,
                              (down) => _game.left = down,
                            ),
                            const SizedBox(width: 10),
                            _Control(
                              'Derecha',
                              Icons.arrow_forward,
                              (down) => _game.right = down,
                            ),
                            const Spacer(),
                            _Control('Saltar', Icons.arrow_upward, (down) {
                              if (down) _game.jump();
                            }),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Flechas o A/D para moverte · Espacio, ↑ o W para saltar',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: CravColors.beige,
                            fontSize: 12,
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
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label $value',
      style: const TextStyle(
        color: Color(0xffffd181),
        fontFamily: 'monospace',
        fontSize: 14,
        fontWeight: FontWeight.bold,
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
              color: const Color(0xff663630),
              border: Border.all(color: const Color(0xffb66d47), width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: CravColors.beige),
                if (label == 'Saltar') ...[
                  const SizedBox(width: 6),
                  Text(label, style: const TextStyle(color: CravColors.beige)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
