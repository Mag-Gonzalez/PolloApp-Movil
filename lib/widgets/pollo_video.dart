import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../theme/crav_theme.dart';
import '../widgets/crav_text.dart';
import '../widgets/responsive.dart';

/// Pollo animado de la web (clips recortados del video original).
///
/// - Idle en bucle nativo.
/// - Al tocar/clic reproduce la reacción y vuelve al idle.
/// - Se pausa cuando la app pasa a segundo plano o la sección sale del
///   viewport (prop [active]).
/// - Respeta `MediaQuery.disableAnimations`.
class PolloVideo extends StatefulWidget {
  const PolloVideo({
    super.key,
    required this.width,
    this.flip = false,
    this.active = true,
    this.float = true,
    this.framed = true,
    this.matteColor = CravColors.beige,
    this.semanticLabel =
        'Pollo animado de CRAV CHICKEN. Toca para ver su reacción.',
  });

  final double width;
  final bool flip;
  final bool active;
  final bool float;
  final bool framed;

  /// Color de la sección sobre la que se apoya el pollo.
  ///
  /// El vídeo original trae fondo blanco. Con `multiply` el blanco se funde
  /// con este color y el recorte deja de parecer una tarjeta.
  final Color matteColor;
  final String semanticLabel;

  @override
  State<PolloVideo> createState() => _PolloVideoState();
}

class _PolloVideoState extends State<PolloVideo>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _idleAsset = 'assets/videos/pollo_idle.mp4';
  static const _reactionAsset = 'assets/videos/pollo_reaction.mp4';
  static const _posterAsset = 'assets/images/pollo_poster.png';

  late final AnimationController _floatController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3800),
  );

  VideoPlayerController? _idle;
  VideoPlayerController? _reaction;
  bool _ready = false;
  bool _failed = false;
  bool _reacting = false;
  bool _focused = false;
  bool _appPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupVideos();
  }

  Future<void> _setupVideos() async {
    VideoPlayerController? idle;
    VideoPlayerController? reaction;
    try {
      idle = VideoPlayerController.asset(
        _idleAsset,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      reaction = VideoPlayerController.asset(
        _reactionAsset,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );

      await idle.initialize();
      await reaction.initialize();
      await idle.setLooping(true);
      await idle.setVolume(0);
      await reaction.setLooping(false);
      await reaction.setVolume(0);

      if (!mounted) {
        await _safeDispose(idle);
        await _safeDispose(reaction);
        return;
      }

      reaction.addListener(_handleReactionTick);
      setState(() {
        _idle = idle;
        _reaction = reaction;
        _ready = true;
      });
      if (widget.active) await idle.play();
    } catch (_) {
      await _safeDispose(idle);
      await _safeDispose(reaction);
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  /// Los plugins de vídeo no existen en tests ni en algunas plataformas;
  /// liberar nunca debe romper la app.
  Future<void> _safeDispose(VideoPlayerController? controller) async {
    if (controller == null) return;
    try {
      await controller.dispose();
    } catch (_) {
      // Sin plugin no hay nada que liberar.
    }
  }

  void _handleReactionTick() {
    final reaction = _reaction;
    if (!_reacting || reaction == null) return;
    final value = reaction.value;
    if (!value.isInitialized) return;
    final almostDone =
        value.position >= value.duration - const Duration(milliseconds: 70);
    if (almostDone) _finishReaction();
  }

  void _triggerReaction() {
    final idle = _idle;
    final reaction = _reaction;
    if (!_ready || idle == null || reaction == null || _failed) return;
    if (_reacting) {
      reaction.seekTo(Duration.zero);
      reaction.play();
      return;
    }

    setState(() => _reacting = true);
    idle.pause();
    reaction.seekTo(Duration.zero).then((_) {
      if (mounted && _reacting) reaction.play();
    });
  }

  void _finishReaction() {
    if (!mounted) return;
    setState(() => _reacting = false);
    if (widget.active && !_appPaused) {
      _idle?.play();
    }
  }

  @override
  void didUpdateWidget(PolloVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    if (widget.active && !_reacting && !_appPaused) {
      _idle?.play();
    } else if (!widget.active) {
      _idle?.pause();
      _reaction?.pause();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = context.reduceMotion;
    if (reduce) {
      _floatController
        ..stop()
        ..value = 0;
    } else if (widget.float && !_floatController.isAnimating) {
      _floatController.repeat();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final paused = state != AppLifecycleState.resumed;
    _appPaused = paused;
    if (paused) {
      _idle?.pause();
      _reaction?.pause();
    } else if (widget.active && !_reacting) {
      _idle?.play();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _floatController.dispose();
    _reaction?.removeListener(_handleReactionTick);
    _safeDispose(_idle);
    _safeDispose(_reaction);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = context.reduceMotion;
    final useFloat = widget.float && !reduce;

    Widget card = _buildCard();

    if (useFloat) {
      card = AnimatedBuilder(
        animation: _floatController,
        builder: (context, child) {
          final offset = math.sin(_floatController.value * math.pi * 2) * 4.5;
          return Transform.translate(offset: Offset(0, offset), child: child);
        },
        child: card,
      );
    }

    return FocusableActionDetector(
      enabled: !_failed,
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _triggerReaction();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        label: widget.semanticLabel,
        hint: 'Activa la reacción del pollo',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _triggerReaction,
          child: card,
        ),
      ),
    );
  }

  Widget _buildCard() {
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(widget.framed ? 17 : 10),
      child: AspectRatio(
        aspectRatio: 460 / 648,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              // El video original trae fondo blanco. `multiply` lo funde con
              // el color de la sección: el blanco pasa a ser beige/cream y el
              // pollo deja de verse como una tarjeta pegada.
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  widget.matteColor,
                  BlendMode.multiply,
                ),
                child: Transform.flip(
                  flipX: widget.flip,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        _posterAsset,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                        semanticLabel: 'Pollo CRAV CHICKEN',
                      ),
                      if (_ready && !_failed) ...[
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 170),
                          opacity: _reacting ? 0 : 1,
                          child: VideoPlayer(_idle!),
                        ),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 170),
                          opacity: _reacting ? 1 : 0,
                          child: VideoPlayer(_reaction!),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (widget.framed)
              Positioned(
                right: 8,
                bottom: 8,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: CravColors.crav.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'Toca',
                      style: TextStyle(
                        fontFamily: CravFonts.chunky,
                        color: CravColors.beige,
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (!widget.framed) {
      return SizedBox(
        width: widget.width,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _focused ? CravColors.red : Colors.transparent,
              width: 3,
            ),
          ),
          child: content,
        ),
      );
    }

    return SizedBox(
      width: widget.width,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: CravColors.cream,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _focused ? CravColors.red : CravColors.crav,
            width: _focused ? 4 : 2.6,
          ),
          boxShadow: hardShadow(dx: 8, dy: 8),
        ),
        child: content,
      ),
    );
  }
}
