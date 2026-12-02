import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'responsive.dart';

/// El recorte transparente conserva las coordenadas de los clips originales.
class PolloAnimation extends StatefulWidget {
  const PolloAnimation({
    super.key,
    required this.width,
    required this.flip,
    required this.active,
    this.floating = true,
    this.semanticLabel = 'Pollo animado de CRAV CHICKEN',
  });

  final double width;
  final bool flip;
  final bool active;
  final bool floating;
  final String semanticLabel;

  @override
  State<PolloAnimation> createState() => _PolloAnimationState();
}

class _PolloAnimationState extends State<PolloAnimation>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _crop = Rect.fromLTRB(17, 0, 430, 642);
  static const _idleFrames = 15;
  static const _reactionFrames = 40;
  static const _idleDuration = Duration(seconds: 1);
  static const _reactionDuration = Duration(microseconds: 2666667);

  late final _frames = AnimationController(vsync: this, duration: _idleDuration)
    ..addStatusListener(_finishReaction);
  late final _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3800),
  );

  bool _reacting = false;
  bool _paused = false;
  bool _reduceMotion = false;
  bool _focused = false;

  bool get _canAnimate => widget.active && !_paused && !_reduceMotion;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _paused =
        (binding.lifecycleState ?? AppLifecycleState.resumed) !=
        AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = context.reduceMotion;
    if (_reduceMotion) {
      _reacting = false;
      _frames.value = 0;
      _float.value = 0;
    }
    _syncPlayback();
  }

  @override
  void didUpdateWidget(PolloAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active ||
        oldWidget.floating != widget.floating) {
      _syncPlayback();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
    _syncPlayback();
  }

  void _syncPlayback() {
    if (!_canAnimate) {
      _frames.stop();
      _float.stop();
      return;
    }

    if (widget.floating) {
      if (!_float.isAnimating) _float.repeat();
    } else {
      _float.value = 0;
    }
    if (_frames.isAnimating) return;

    if (_reacting) {
      _frames.forward();
    } else {
      _frames.repeat(period: _idleDuration);
    }
  }

  void _react() {
    if (!_canAnimate) return;
    setState(() => _reacting = true);
    _frames
      ..duration = _reactionDuration
      ..forward(from: 0);
  }

  void _finishReaction(AnimationStatus status) {
    if (!_reacting || status != AnimationStatus.completed) return;
    setState(() => _reacting = false);
    _frames.value = 0;
    _syncPlayback();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _frames.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = (widget.width - 6) / 460;
    return FocusableActionDetector(
      enabled: !_reduceMotion,
      mouseCursor: _reduceMotion
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onShowFocusHighlight: (focused) => setState(() => _focused = focused),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _react();
            return null;
          },
        ),
      },
      child: Semantics(
        button: !_reduceMotion,
        label: widget.semanticLabel,
        hint: _reduceMotion ? null : 'Activa la reacción del pollo',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _reduceMotion ? null : _react,
          child: SizedBox(
            width: widget.width,
            height: 648 * scale + 6,
            child: AnimatedBuilder(
              animation: _float,
              builder: (context, child) {
                final dy = math.sin(_float.value * math.pi * 2) * 4.5;
                return Transform.translate(offset: Offset(0, dy), child: child);
              },
              child: Transform.scale(
                scale: _focused ? 1.025 : 1,
                child: Transform.flip(
                  flipX: widget.flip,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 3 + _crop.left * scale,
                        top: 3 + _crop.top * scale,
                        width: _crop.width * scale,
                        height: _crop.height * scale,
                        child: AnimatedBuilder(
                          animation: _frames,
                          builder: (context, _) {
                            final count = _reacting
                                ? _reactionFrames
                                : _idleFrames;
                            final frame = math.min(
                              count - 1,
                              (_frames.value * count).floor(),
                            );
                            final clip = _reacting ? 'reaction' : 'idle';
                            final index = frame.toString().padLeft(3, '0');
                            return Image.asset(
                              'assets/pollo_frames/${clip}_$index.png',
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                              excludeFromSemantics: true,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
