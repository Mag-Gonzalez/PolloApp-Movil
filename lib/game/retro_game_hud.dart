import 'package:material_ui/material_ui.dart';

import 'crav_game.dart';
import 'pixel_art.dart';

const _gold = Color(0xffffce79);
const _cream = Color(0xffffefd1);
const _red = Color(0xffed654b);
const _muted = Color(0xffe0ab7f);
const _rim = Color(0xffad6c40);
const _well = Color(0xff25150f);

class RetroGameHud extends StatelessWidget {
  const RetroGameHud({super.key, required this.game, this.showPause = true});

  final CravGame game;
  final bool showPause;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _HudFrame(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<GameHud>(
              valueListenable: game.hud,
              builder: (context, state, _) => Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: ValueListenableBuilder<RunStats>(
                      valueListenable: game.run,
                      builder: (context, run, _) => _Stat(
                        label: 'NIVEL',
                        value: run.difficulty,
                        child: RetroPixelText(
                          run.difficulty.toString().padLeft(2, '0'),
                          color: _cream,
                          scale: 2,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 15,
                    child: _Stat(
                      label: 'PUNTOS',
                      value: state.score,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _IconPixels(_burger, _burgerColors, scale: 2),
                          const SizedBox(width: 4),
                          RetroPixelText(
                            state.score.toString().padLeft(4, '0'),
                            color: _gold,
                            scale: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 12,
                    child: _Stat(
                      label: 'SALSAS',
                      value: state.sauces,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _IconPixels(
                            _sauceBottle,
                            saucePalette,
                            scale: 2,
                          ),
                          const SizedBox(width: 4),
                          RetroPixelText(
                            '${state.sauces}',
                            color: _gold,
                            scale: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 13,
                    child: _Stat(
                      label: 'VIDAS',
                      value: state.lives,
                      flash: _red,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < CravGame.startingLives; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 1,
                              ),
                              child: _IconPixels(
                                _heart,
                                i < state.lives ? _heartFull : _heartEmpty,
                                scale: 2,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (showPause)
                    ValueListenableBuilder<bool>(
                      valueListenable: game.playerPaused,
                      builder: (context, paused, _) => _PauseButton(
                        paused: paused,
                        onPressed: state.lives == 0 ? null : game.togglePause,
                      ),
                    ),
                ],
              ),
            ),
            ValueListenableBuilder<RunStats>(
              valueListenable: game.run,
              builder: (context, run, _) => Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Semantics(
                      label: 'Distancia máxima',
                      value: '${run.meters} m',
                      child: RetroPixelText(
                        'DIST ${run.meters} M',
                        color: _cream,
                      ),
                    ),
                    Semantics(
                      label: 'Récord personal',
                      value: '${run.record} m',
                      child: RetroPixelText(
                        'RECORD ${run.record} M',
                        color: _gold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2),
            ValueListenableBuilder<int>(
              valueListenable: game.progress,
              builder: (context, progress, _) => Semantics(
                container: true,
                explicitChildNodes: true,
                label: 'Progreso del capítulo',
                value: '$progress %',
                child: Row(
                  children: [
                    Expanded(
                      child: CustomPaint(
                        size: const Size(0, 6),
                        painter: _ProgressTrack(progress),
                      ),
                    ),
                    const SizedBox(width: 3),
                    ValueListenableBuilder<RunStats>(
                      valueListenable: game.run,
                      builder: (context, run, _) => Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text(
                          game.chapter.hudLabel,
                          maxLines: 1,
                          style: const TextStyle(
                            color: _muted,
                            fontFamily: 'monospace',
                            fontSize: 8,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                    const _IconPixels(_flag, _controlColors),
                    ValueListenableBuilder<({PowerUp power, int seconds})?>(
                      valueListenable: game.activePower,
                      builder: (context, active, _) {
                        if (active == null) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Semantics(
                            container: true,
                            label: active.power.label,
                            value: '${active.seconds} s',
                            child: RetroPixelText(
                              '${active.power.label} ${active.seconds}',
                              color: active.power.color,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.child,
    this.flash = _gold,
  });

  final String label;
  final int value;
  final Widget child;
  final Color flash;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      value: '$value',
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: Color(0xff633c29))),
        ),
        child: SizedBox(
          height: 36,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 10,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RetroPixelText(label, color: _muted, scale: 2),
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 14,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 230),
                    layoutBuilder: (current, _) => current ?? const SizedBox(),
                    transitionBuilder: (child, animation) => AnimatedBuilder(
                      animation: animation,
                      child: child,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(
                          0,
                          -(2 * (1 - animation.value)).roundToDouble(),
                        ),
                        child: ColoredBox(
                          color: flash.withValues(
                            alpha: 0.35 * (1 - animation.value),
                          ),
                          child: child!,
                        ),
                      ),
                    ),
                    child: Padding(
                      key: ValueKey(value),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: child,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PauseButton extends StatelessWidget {
  const _PauseButton({required this.paused, required this.onPressed});

  final bool paused;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 49,
      height: 40,
      child: TextButton(
        style: TextButton.styleFrom(
          shape: const RoundedRectangleBorder(),
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: onPressed,
        child: Semantics(
          label: paused ? 'Reanudar partida' : 'Pausar partida',
          child: Opacity(
            opacity: onPressed == null ? 0.45 : 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _IconPixels(paused ? _play : _pause, _controlColors, scale: 2),
                const SizedBox(height: 4),
                RetroPixelText(
                  paused ? 'SEGUIR' : 'PAUSA',
                  color: _gold,
                  scale: 2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RetroPauseLabel extends StatelessWidget {
  const RetroPauseLabel({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Partida en pausa',
    child: const CustomPaint(
      painter: _HudFrame(),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: RetroPixelText('PAUSA', color: _cream, scale: 3),
      ),
    ),
  );
}

class _HudFrame extends CustomPainter {
  const _HudFrame();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outline = Path()
      ..moveTo(4, 0)
      ..lineTo(w - 4, 0)
      ..lineTo(w - 4, 2)
      ..lineTo(w - 2, 2)
      ..lineTo(w - 2, 4)
      ..lineTo(w, 4)
      ..lineTo(w, h - 4)
      ..lineTo(w - 2, h - 4)
      ..lineTo(w - 2, h - 2)
      ..lineTo(w - 4, h - 2)
      ..lineTo(w - 4, h)
      ..lineTo(4, h)
      ..lineTo(4, h - 2)
      ..lineTo(2, h - 2)
      ..lineTo(2, h - 4)
      ..lineTo(0, h - 4)
      ..lineTo(0, 4)
      ..lineTo(2, 4)
      ..lineTo(2, 2)
      ..lineTo(4, 2)
      ..close();
    canvas.drawPath(
      outline,
      Paint()
        ..color = _rim
        ..isAntiAlias = false,
    );
    pixelRect(canvas, 2, 4, w - 4, h - 8, _well);
    pixelRect(canvas, 4, 2, w - 8, h - 4, _well);
    pixelRect(canvas, 6, 2, w - 12, 1, const Color(0xff754425));
  }

  @override
  bool shouldRepaint(_HudFrame oldDelegate) => false;
}

class _ProgressTrack extends CustomPainter {
  const _ProgressTrack(this.progress);

  final int progress;

  @override
  void paint(Canvas canvas, Size size) {
    pixelRect(canvas, 0, 0, size.width, size.height, const Color(0xff68412d));
    pixelRect(
      canvas,
      1,
      1,
      size.width - 2,
      size.height - 2,
      const Color(0xff150d09),
    );
    final filled = ((size.width - 2) * progress / 100).floorToDouble();
    pixelRect(canvas, 1, 1, filled, 3, _rim);
    pixelRect(canvas, 1, 1, filled, 1, _gold);
  }

  @override
  bool shouldRepaint(_ProgressTrack oldDelegate) =>
      oldDelegate.progress != progress;
}

class RetroPixelText extends StatelessWidget {
  const RetroPixelText(
    this.text, {
    super.key,
    required this.color,
    this.scale = 1,
  });

  final String text;
  final Color color;
  final int scale;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (var line = 0; line < 5; line++)
        text
            .split('')
            .map((letter) {
              final normalized = switch (letter) {
                'Á' => 'A',
                'É' => 'E',
                'Í' => 'I',
                'Ó' => 'O',
                'Ú' => 'U',
                'Ñ' => 'N',
                _ => letter,
              };
              final bits = (_glyphs[normalized] ?? _glyphs[' ']!)[line];
              return bits.toRadixString(2).padLeft(3, '0');
            })
            .join('0'),
    ];
    return _IconPixels(rows, {'1': color}, scale: scale);
  }
}

class _IconPixels extends StatelessWidget {
  const _IconPixels(this.rows, this.palette, {this.scale = 1});

  final List<String> rows;
  final Map<String, Color> palette;
  final int scale;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(
      (rows.first.length * scale).toDouble(),
      (rows.length * scale).toDouble(),
    ),
    painter: _SpritePainter(rows, palette, scale),
  );
}

class _SpritePainter extends CustomPainter {
  const _SpritePainter(this.rows, this.palette, this.scale);

  final List<String> rows;
  final Map<String, Color> palette;
  final int scale;

  @override
  void paint(Canvas canvas, Size size) =>
      pixelSprite(canvas, rows, palette, 0, 0, scale: scale);

  @override
  bool shouldRepaint(_SpritePainter oldDelegate) =>
      oldDelegate.rows != rows ||
      oldDelegate.palette != palette ||
      oldDelegate.scale != scale;
}

const _burger = [
  '..GGGG..',
  '.GGGSGG.',
  'GGSGGGGG',
  '.LLLLLL.',
  '.RRRRRR.',
  '.BBBBBB.',
  '..GGGG..',
];
const _burgerColors = {
  'G': _gold,
  'S': _cream,
  'L': Color(0xffb7ae58),
  'R': _red,
  'B': Color(0xff9f5329),
};
const _sauceBottle = [
  '..##..',
  '..#L#.',
  '.#LL#.',
  '.#WL#.',
  '.#WL#.',
  '.#LL#.',
  '..##..',
];
const _heart = [
  '.HH.HH.',
  'HLHHHHH',
  'HHHHHHH',
  '.HHHHH.',
  '..HHH..',
  '...H...',
];
const _heartFull = {'H': _red, 'L': Color(0xffffb687)};
const _heartEmpty = {'H': Color(0xff6a4030), 'L': Color(0xff84563c)};
const _pause = ['X..X', 'X..X', 'X..X', 'X..X', 'X..X'];
const _play = ['X...', 'XXX.', 'XXXX', 'XXX.', 'X...'];
const _flag = ['XXX.', 'XXXX', 'XXX.', 'X...', 'X...', 'X...'];
const _controlColors = {'X': _gold};

// Each number encodes a row of three pixels in the HUD alphabet.
const _glyphs = <String, List<int>>{
  '0': [7, 5, 5, 5, 7],
  '1': [2, 6, 2, 2, 7],
  '2': [7, 1, 7, 4, 7],
  '3': [7, 1, 7, 1, 7],
  '4': [5, 5, 7, 1, 1],
  '5': [7, 4, 7, 1, 7],
  '6': [7, 4, 7, 5, 7],
  '7': [7, 1, 2, 2, 2],
  '8': [7, 5, 7, 5, 7],
  '9': [7, 5, 7, 1, 7],
  ' ': [0, 0, 0, 0, 0],
  'B': [6, 5, 6, 5, 6],
  'C': [7, 4, 4, 4, 7],
  'A': [2, 5, 7, 5, 5],
  'D': [6, 5, 5, 5, 6],
  'E': [7, 4, 6, 4, 7],
  'G': [7, 4, 5, 5, 7],
  'I': [7, 2, 2, 2, 7],
  'L': [4, 4, 4, 4, 7],
  'M': [5, 7, 7, 5, 5],
  'N': [5, 7, 7, 7, 5],
  'O': [7, 5, 5, 5, 7],
  'P': [6, 5, 6, 4, 4],
  'R': [6, 5, 6, 5, 5],
  'S': [7, 4, 7, 1, 7],
  'T': [7, 2, 2, 2, 2],
  'U': [5, 5, 5, 5, 7],
  'V': [5, 5, 5, 5, 2],
  'F': [7, 4, 6, 4, 4],
  'H': [5, 5, 7, 5, 5],
  'J': [1, 1, 1, 5, 7],
  'Q': [7, 5, 5, 7, 1],
  'X': [5, 5, 2, 5, 5],
  'K': [5, 6, 4, 6, 5],
  'Y': [5, 5, 2, 2, 2],
  'Z': [7, 1, 2, 4, 7],
  'W': [5, 5, 7, 7, 5],
  '/': [1, 1, 2, 4, 4],
  '>': [4, 2, 1, 2, 4],
  '.': [0, 0, 0, 0, 2],
  ':': [0, 2, 0, 2, 0],
  '—': [0, 0, 7, 0, 0],
  '¡': [2, 0, 2, 2, 2],
  '!': [2, 2, 2, 0, 2],
};
