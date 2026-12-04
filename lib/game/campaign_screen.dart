import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'campaign_progress.dart';
import 'campaign_ui.dart';
import 'game_chapter.dart';
import 'game_audio.dart';
import 'game_audio_cues.dart';
import 'game_audio_settings.dart';
import 'game_screen.dart';

enum _Page {
  menu,
  story,
  chapter,
  chapterTwoStory,
  chapterThreeStory,
  ending,
  victory,
  chapters,
  development,
  controls,
  audio,
  archive,
}

class CampaignScreen extends StatefulWidget {
  const CampaignScreen({super.key, this.audio});

  final GameAudio? audio;

  @override
  State<CampaignScreen> createState() => _CampaignScreenState();
}

class _CampaignScreenState extends State<CampaignScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambience;
  final _locksOrientation =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  final _focus = FocusNode();
  final _save = const CampaignProgress();
  _Page _page = _Page.menu;
  bool _hasValley = false;
  bool _hasForest = false;
  bool get _hasKitchen => _chapterStats[2] != null;
  List<ChapterStats?> _chapterStats = [null, null, null];
  ChapterStats? _finalRun;
  bool get _hasFragment => _hasValley || _hasForest;
  bool _launching = false;
  late final Future<void> _initialProgress;
  int _selection = 0;
  int _storyIndex = 0;

  static const _story = [
    (
      title: 'LA RECETA PROHIBIDA',
      description: 'El Reino Gastronómico vivía en paz hasta que un misterioso chef robó la Gran Receta y convirtió a sus habitantes en monstruos.',
      art: 'Un chef se lleva un libro brillante ante el castillo.',
    ),
    (
      title: 'EL GRAN BANQUETE',
      description: 'El chef capturó a todos los pollos para preparar su banquete definitivo. Sin embargo, uno de ellos consiguió escapar.',
      art: 'El pollo escapa de la cocina mientras sus compañeros siguen enjaulados.',
    ),
    (
      title: 'LA ÚLTIMA ESPERANZA',
      description: 'Derrota a los guardianes, recupera los fragmentos de la Gran Receta y rescata a tus compañeros.',
      art: 'El pollo contempla la fortaleza desde una colina.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (_locksOrientation) {
      unawaited(
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]),
      );
    }
    _ambience = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    _initialProgress = _loadProgress();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAmbience();
  }

  Future<void> _loadProgress() async {
    final flags = await Future.wait([
      _save.hasValleyFragment(),
      _save.hasForestFragment(),
    ]);
    final stats = await Future.wait([
      for (var chapter = 1; chapter <= 3; chapter++)
        _save.chapterStats(chapter),
    ]);
    if (mounted) {
      setState(() {
        _chapterStats = stats;
        _hasValley |= flags[0] || flags[1] || _hasKitchen;
        _hasForest |= flags[1] || _hasKitchen;
      });
    }
  }

  void _syncAmbience() {
    final active =
        _page == _Page.menu && !MediaQuery.disableAnimationsOf(context);
    if (active && !_ambience.isAnimating) _ambience.repeat();
    if (!active && _ambience.isAnimating) _ambience.stop();
  }

  @override
  void dispose() {
    if (_locksOrientation) {
      // The storefront uses the platform's default orientation policy.
      unawaited(SystemChrome.setPreferredOrientations([]));
    }
    widget.audio?.close();
    _focus.dispose();
    _ambience.dispose();
    super.dispose();
  }

  void _change(_Page next) {
    setState(() => _page = next);
    _syncAmbience();
    widget.audio?.suspend(false);
    widget.audio?.scene(switch (next) {
      _Page.story ||
      _Page.chapter ||
      _Page.chapterTwoStory ||
      _Page.chapterThreeStory ||
      _Page.ending => GameTrack.story,
      _Page.victory => GameTrack.victory,
      _ => GameTrack.menu,
    });
    _focus.requestFocus();
  }

  Future<void> _start() async {
    await _initialProgress;
    if (!mounted || _page != _Page.menu || _launching) return;
    _launching = true;
    try {
      if (_hasFragment) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('¿Empezar una nueva aventura?'),
            content: const Text('Se borrarán los fragmentos guardados.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('CANCELAR'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('NUEVA AVENTURA'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        await _save.reset();
        if (!mounted) return;
        _hasValley = _hasForest = false;
        _chapterStats = [null, null, null];
        _finalRun = null;
      }
      _storyIndex = 0;
      _change(_Page.story);
    } finally {
      _launching = false;
    }
  }

  void _continue() {
    _finalRun = null;
    _change(
      _hasKitchen
          ? _Page.victory
          : _hasForest
          ? _Page.chapterThreeStory
          : _Page.chapterTwoStory,
    );
  }

  void _replayAdventure() {
    _storyIndex = 0;
    _change(_Page.story);
  }

  void _nextEnding() {
    if (_storyIndex == 0) {
      setState(() => _storyIndex = 1);
    } else {
      _change(_Page.victory);
    }
  }

  void _advanceStory() {
    if (_storyIndex == _story.length - 1) {
      _change(_Page.chapter);
    } else {
      setState(() => _storyIndex++);
    }
  }

  Future<void> _play(GameChapter chapter, {bool practice = false}) async {
    if (_launching) return;
    _launching = true;
    final exit = await Navigator.of(context).push<GameExit>(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          chapter: chapter,
          practice: practice,
          audio: widget.audio,
          onFinalRun: (stats) => _finalRun = stats,
        ),
      ),
    );
    if (!mounted) return;
    _launching = false;
    await _loadProgress();
    if (!mounted) return;
    if (exit == GameExit.ending) {
      _storyIndex = 0;
      _change(_Page.ending);
    } else if (practice) {
      _change(_Page.development);
    } else if (exit == GameExit.nextChapter) {
      _change(
        chapter.isValley ? _Page.chapterTwoStory : _Page.chapterThreeStory,
      );
    } else {
      _change(exit == GameExit.completed ? _Page.archive : _Page.menu);
    }
  }

  void _startChapterTwo() => _change(_Page.chapterTwoStory);

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final key = e.logicalKey;
    widget.audio?.retryPlayback();
    if (key == LogicalKeyboardKey.escape && _page != _Page.menu) {
      _change(_Page.menu);
      return KeyEventResult.handled;
    }
    if (_page == _Page.menu &&
        (key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.arrowDown)) {
      widget.audio?.effect(GameSound.menuMove, interface: true);
      final direction = key == LogicalKeyboardKey.arrowUp ? -1 : 1;
      setState(() {
        do {
          _selection = (_selection + direction) % _menuActions.length;
        } while (_selection == 1 && !_hasFragment);
      });
      return KeyEventResult.handled;
    }
    if (key != LogicalKeyboardKey.enter &&
        key != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    if (_page == _Page.audio) return KeyEventResult.ignored;
    widget.audio?.effect(GameSound.menuConfirm, interface: true);
    switch (_page) {
      case _Page.menu:
        _menuActions[_selection]?.call();
      case _Page.story:
        _advanceStory();
      case _Page.chapter:
        _play(GameChapter.valley);
      case _Page.chapterTwoStory:
        _play(GameChapter.forest);
      case _Page.chapterThreeStory:
        _play(GameChapter.kitchen);
      case _Page.ending:
        _nextEnding();
      case _Page.victory:
      case _Page.audio:
      case _Page.chapters:
      case _Page.development:
        return KeyEventResult.ignored;
      case _Page.controls:
      case _Page.archive:
        _change(_Page.menu);
    }
    return KeyEventResult.handled;
  }

  List<VoidCallback?> get _menuActions => [
    _start,
    _hasFragment ? _continue : null,
    () => _change(_Page.chapters),
    () => _change(_Page.controls),
    if (widget.audio != null) () => _change(_Page.audio),
    () => Navigator.of(context).maybePop(),
    if (kDebugMode) () => _change(_Page.development),
  ];

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return GameAudioScope(
      audio: widget.audio,
      child: PopScope<void>(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) widget.audio?.endScene();
        },
        child: Scaffold(
          backgroundColor: campaignInk,
          body: Focus(
            focusNode: _focus,
            autofocus: true,
            onKeyEvent: _key,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: _ambience,
                  builder: (context, _) => Image.asset(
                    'assets/game/campaign/menu.png',
                    alignment: Alignment(
                      math.sin(_ambience.value * 2 * math.pi) * .17,
                      0,
                    ),
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.none,
                    excludeFromSemantics: true,
                    gaplessPlayback: true,
                  ),
                ),
                ColoredBox(
                  color: _page == _Page.menu
                      ? const Color(0x6b241822)
                      : const Color(0xbb241822),
                ),
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(0, constraints.maxHeight - 40),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: AnimatedSwitcher(
                              duration: duration,
                              child: KeyedSubtree(
                                key: ValueKey((_page, _storyIndex)),
                                child: switch (_page) {
                                  _Page.menu => _menu(),
                                  _Page.story => _storyCard(),
                                  _Page.chapter => _chapter(),
                                  _Page.controls => _panel(
                                    'CONTROLES',
                                    const CampaignControls(),
                                    [
                                      CampaignButton(
                                        'VOLVER',
                                        () => _change(_Page.menu),
                                      ),
                                    ],
                                  ),
                                  _Page.audio => _panel(
                                    'AUDIO',
                                    GameAudioSettings(widget.audio!),
                                    [
                                      CampaignButton(
                                        'VOLVER',
                                        () => _change(_Page.menu),
                                      ),
                                    ],
                                  ),
                                  _Page.chapterTwoStory =>
                                    _chapterTwoStoryCard(),
                                  _Page.chapterThreeStory =>
                                    _chapterThreeStoryCard(),
                                  _Page.ending => _endingCard(),
                                  _Page.victory => _victory(),
                                  _Page.chapters => _chapterSelector(),
                                  _Page.development => _chapterSelector(
                                    practice: true,
                                  ),
                                  _Page.archive => _archive(),
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _menu() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const CampaignHeading('POLLO EN FUGA', scale: 6),
      const SizedBox(height: 12),
      const CampaignHeading('LA RECETA PROHIBIDA', scale: 3),
      const SizedBox(height: 10),
      AnimatedBuilder(
        animation: _ambience,
        builder: (context, _) {
          final step = (_ambience.value * 12 / .26).floor() % 4;
          return Image.asset(
            'assets/game/campaign/idle_$step.png',
            width: 100,
            height: 100,
            filterQuality: FilterQuality.none,
            gaplessPlayback: true,
            semanticLabel: 'Pollo protagonista',
          );
        },
      ),
      const SizedBox(height: 8),
      SizedBox(
        width: 244,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, label) in [
              'START',
              'CONTINUAR',
              'SELECCIONAR NIVEL',
              'CONTROLES',
              if (widget.audio != null) 'AUDIO',
              'SALIR',
              if (kDebugMode) 'DESARROLLO',
            ].indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: CampaignButton(
                  label,
                  _menuActions[i],
                  selected: i == _selection,
                  onHover: (hover) {
                    if (hover && _selection != i && _menuActions[i] != null) {
                      widget.audio?.effect(GameSound.menuMove, interface: true);
                      setState(() => _selection = i);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 13),
      const Text(
        'ENTER PARA EMPEZAR',
        style: TextStyle(
          letterSpacing: 2,
          fontSize: 10,
          color: campaignCream,
          fontFamily: 'monospace',
        ),
      ),
    ],
  );

  Widget _storyCard() {
    final s = _story[_storyIndex];
    return _panel(
      'PRÓLOGO 0${_storyIndex + 1}/03',
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 192 / 105,
            child: Image.asset(
              'assets/game/campaign/story_${_storyIndex + 1}.png',
              width: double.infinity,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
              semanticLabel: s.art,
            ),
          ),
          const SizedBox(height: 17),
          CampaignHeading(s.title, scale: 2),
          const SizedBox(height: 10),
          Text(
            s.description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              height: 1.35,
              color: campaignCream,
            ),
          ),
          if (_storyIndex == 2) ...[
            const SizedBox(height: 8),
            const Text(
              '¡Esta vez, tú no serás el plato principal!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: campaignGold,
              ),
            ),
          ],
        ],
      ),
      [
        CampaignButton('OMITIR', () => _change(_Page.chapter)),
        CampaignButton(
          _storyIndex == 2 ? 'COMENZAR AVENTURA' : 'CONTINUAR >',
          _advanceStory,
          selected: true,
        ),
      ],
    );
  }

  Widget _chapter() => _panel(
    'CAPÍTULO I',
    const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CampaignHeading('VALLE DE HAMBURGUESAS', scale: 3),
        SizedBox(height: 14),
        Text(
          'Derrota al Rey Hamburguesa, recupera el primer fragmento de la Gran Receta y llévalo hasta la bandera.',
          textAlign: TextAlign.center,
          style: TextStyle(color: campaignCream, fontSize: 16, height: 1.4),
        ),
      ],
    ),
    [
      CampaignButton(
        'ENTRAR AL VALLE',
        () => _play(GameChapter.valley),
        selected: true,
      ),
    ],
  );

  Widget _chapterTwoStoryCard() => _panel(
    'CAPÍTULO II',
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 192 / 105,
          child: Image.asset(
            'assets/game/campaign/story_forest.png',
            width: double.infinity,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.none,
            semanticLabel: 'El pollo observa un jardín de plantas carnívoras bajo una luz verdosa.',
          ),
        ),
        const SizedBox(height: 17),
        const CampaignHeading('RAÍCES DE LA CORRUPCIÓN', scale: 2),
        const SizedBox(height: 10),
        const Text(
          'Tras derrotar al Rey Hamburguesa, el pequeño pollo siguió el rastro de la Gran Receta hasta un bosque donde las plantas habían cobrado vida. Entre sus raíces se escondía el segundo fragmento.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, height: 1.35, color: campaignCream),
        ),
      ],
    ),
    [
      CampaignButton(
        'CONTINUAR AVENTURA',
        () => _play(GameChapter.forest),
        selected: true,
      ),
    ],
  );

  Widget _illustratedCard({
    required String title,
    required String image,
    required String art,
    required String description,
    required String button,
    required VoidCallback next,
    String? quote,
  }) => _panel(
    title,
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 192 / 105,
          child: Image.asset(
            'assets/game/campaign/$image.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.none,
            semanticLabel: art,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            height: 1.35,
            color: campaignCream,
          ),
        ),
        if (quote != null) ...[
          const SizedBox(height: 10),
          Text(
            quote,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: campaignGold,
            ),
          ),
        ],
      ],
    ),
    [CampaignButton(button, next, selected: true)],
  );

  Widget _chapterThreeStoryCard() => _illustratedCard(
    title: 'CAPÍTULO III — EL ÚLTIMO INGREDIENTE',
    image: 'story_kitchen',
    art: 'El pollo observa la fortaleza del chef entre hornos encendidos y jaulas.',
    description: 'Con dos fragmentos de la Gran Receta recuperados, el pequeño pollo llegó a la cocina prohibida. Los hornos estaban encendidos y el banquete estaba a punto de comenzar. Solo quedaba derrotar al Chef del Caos y liberar a sus compañeros.',
    quote: 'El destino del reino estaba en sus pequeñas patas.',
    button: 'ÚLTIMA MISIÓN',
    next: () => _play(GameChapter.kitchen),
  );

  Widget _endingCard() => _storyIndex == 0
      ? _illustratedCard(
          title: 'LA LIBERTAD',
          image: 'ending_freedom',
          art:
              'Las jaulas se abren y los pollos se reúnen con el protagonista.',
          description: 'El Chef del Caos fue derrotado. Con los tres fragmentos reunidos, la Gran Receta recuperó su poder y todos los pollos fueron liberados.',
          button: 'CONTINUAR',
          next: _nextEnding,
        )
      : _illustratedCard(
          title: 'UN PEQUEÑO HÉROE',
          image: 'ending_dawn',
          art: 'El protagonista y sus compañeros contemplan el amanecer en el Reino Gastronómico.',
          description: 'El gran banquete jamás se celebró. La paz regresó al Reino Gastronómico y aquel pequeño pollo demostró que incluso el más pequeño puede cambiar el destino de todo un reino.',
          quote: 'Esta vez, el pollo no fue el plato principal.',
          button: 'VER RESULTADOS',
          next: _nextEnding,
        );

  Widget _victory() {
    final stats = [
      _chapterStats[0],
      _chapterStats[1],
      _chapterStats[2] ?? _finalRun,
    ];
    final recorded = stats.whereType<ChapterStats>().toList();
    final score = recorded.fold(0, (sum, run) => sum + run.score);
    final seconds = recorded.fold(0, (sum, run) => sum + run.seconds);
    final time =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return _panel(
      '¡AVENTURA COMPLETADA!',
      Column(
        children: [
          Image.asset(
            'assets/game/campaign/recipe.png',
            width: 84,
            height: 84,
            filterQuality: FilterQuality.none,
            semanticLabel: 'Gran Receta restaurada',
          ),
          const CampaignHeading('GRAN RECETA', scale: 2),
          const SizedBox(height: 12),
          Text(
            'FRAGMENTOS: 3/3\nCAPÍTULOS: 3/3\nPOLLOS: RESCATADOS\n\n'
            'PUNTUACIÓN TOTAL: $score\nTIEMPO TOTAL: $time',
            textAlign: TextAlign.center,
            style: const TextStyle(color: campaignCream, height: 1.5),
          ),
          if (recorded.length < stats.length)
            Text(
              'Estadísticas disponibles para ${recorded.length}/3 capítulos.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: campaignGold),
            ),
          const SizedBox(height: 12),
          const CampaignHeading('FIN DEL JUEGO', scale: 2),
        ],
      ),
      [
        CampaignButton('REPETIR AVENTURA', _replayAdventure, selected: true),
        CampaignButton('SELECCIONAR NIVEL', () => _change(_Page.chapters)),
        CampaignButton('MENÚ PRINCIPAL', () => _change(_Page.menu)),
      ],
    );
  }

  Widget _chapterSelector({bool practice = false}) => _panel(
    practice ? 'DESARROLLO' : 'SELECCIONAR CAPÍTULO',
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _chapterRow(
          number: '01',
          title: GameChapter.valley.title,
          art: 'menu.png',
          status: _hasValley ? 'COMPLETADO' : 'DISPONIBLE',
          open: practice
              ? () => _play(GameChapter.valley, practice: true)
              : () => _change(_Page.chapter),
        ),
        _chapterRow(
          number: '02',
          title: GameChapter.forest.title,
          art: 'story_forest.png',
          status: _hasForest
              ? 'COMPLETADO'
              : _hasValley || practice
              ? 'DISPONIBLE'
              : 'BLOQUEADO',
          open: practice
              ? () => _play(GameChapter.forest, practice: true)
              : _hasValley
              ? _startChapterTwo
              : null,
        ),
        _chapterRow(
          number: '03',
          title: GameChapter.kitchen.title,
          art: 'story_kitchen.png',
          status: _hasKitchen
              ? 'COMPLETADO'
              : _hasForest || practice
              ? 'DISPONIBLE'
              : 'BLOQUEADO',
          open: practice
              ? () => _play(GameChapter.kitchen, practice: true)
              : _hasForest
              ? () => _change(_Page.chapterThreeStory)
              : null,
        ),
        if (!practice) ...[const SizedBox(height: 12), _fragmentCount()],
      ],
    ),
    [CampaignButton('VOLVER', () => _change(_Page.menu))],
  );

  Widget _chapterRow({
    required String number,
    required String title,
    required String art,
    required String status,
    VoidCallback? open,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: OutlinedButton(
      onPressed: open,
      style: OutlinedButton.styleFrom(
        foregroundColor: campaignCream,
        disabledForegroundColor: campaignCream,
        padding: const EdgeInsets.all(6),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/game/campaign/$art',
            width: 54,
            height: 36,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.none,
            excludeFromSemantics: true,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('[$number] $title'),
                Text(status, style: const TextStyle(color: campaignGold)),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _fragmentCount() => Text(
    'FRAGMENTOS: ${(_hasValley ? 1 : 0) + (_hasForest ? 1 : 0) + (_hasKitchen ? 1 : 0)}/3',
    style: const TextStyle(color: campaignGold),
  );

  Widget _archive() => _panel(
    'GRAN RECETA',
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _fragmentLine('Fragmento I · Valle de hamburguesas', _hasValley),
        const SizedBox(height: 6),
        _fragmentLine('Fragmento II · Jardín carnívoro', _hasForest),
        const SizedBox(height: 6),
        _fragmentLine(GameChapter.kitchen.fragmentLabel, _hasKitchen),
        _fragmentCount(),
        if (_hasForest && !_hasKitchen) ...[
          const SizedBox(height: 14),
          Text(
            GameChapter.forest.continuation,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: campaignGold,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ],
    ),
    [
      if (_hasValley && !_hasForest)
        CampaignButton('CONTINUAR AL JARDÍN', _startChapterTwo, selected: true),
      if (_hasValley)
        CampaignButton('REJUGAR VALLE', () => _change(_Page.chapter)),
      if (_hasForest) CampaignButton('REJUGAR JARDÍN', _startChapterTwo),
      if (_hasForest)
        CampaignButton(
          _hasKitchen ? 'REJUGAR COCINA' : 'CONTINUAR A LA COCINA',
          () => _change(_Page.chapterThreeStory),
        ),
      CampaignButton('MENÚ', () => _change(_Page.menu)),
    ],
  );

  Widget _fragmentLine(String label, bool recovered) => Text(
    '$label  ${recovered ? '· RECUPERADO' : '· PENDIENTE'}',
    textAlign: TextAlign.center,
    style: TextStyle(
      color: recovered ? campaignGold : campaignCream,
      height: 1.6,
      fontWeight: recovered ? FontWeight.bold : FontWeight.normal,
    ),
  );

  Widget _panel(String title, Widget content, List<Widget> buttons) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: campaignBorder(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CampaignHeading(title),
            const SizedBox(height: 16),
            content,
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: buttons,
            ),
          ],
        ),
      );
}
