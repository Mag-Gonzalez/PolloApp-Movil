import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'campaign_progress.dart';
import 'campaign_ui.dart';
import 'game_screen.dart';

enum _Page { menu, story, chapter, controls, archive }

class CampaignScreen extends StatefulWidget {
  const CampaignScreen({super.key});

  @override
  State<CampaignScreen> createState() => _CampaignScreenState();
}

class _CampaignScreenState extends State<CampaignScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambience;
  final _focus = FocusNode();
  final _save = const CampaignProgress();
  _Page _page = _Page.menu;
  bool _hasFragment = false;
  bool _launching = false;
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
    _ambience = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    _loadProgress();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAmbience();
  }

  Future<void> _loadProgress() async {
    final value = await _save.hasValleyFragment();
    if (mounted) setState(() => _hasFragment |= value);
  }

  void _syncAmbience() {
    final active =
        _page == _Page.menu && !MediaQuery.disableAnimationsOf(context);
    if (active && !_ambience.isAnimating) _ambience.repeat();
    if (!active && _ambience.isAnimating) _ambience.stop();
  }

  @override
  void dispose() {
    _focus.dispose();
    _ambience.dispose();
    super.dispose();
  }

  void _change(_Page next) {
    setState(() => _page = next);
    _syncAmbience();
    _focus.requestFocus();
  }

  void _start() {
    _storyIndex = 0;
    _change(_Page.story);
  }

  void _advanceStory() {
    if (_storyIndex == _story.length - 1) {
      _change(_Page.chapter);
    } else {
      setState(() => _storyIndex++);
    }
  }

  Future<void> _play() async {
    if (_launching) return;
    _launching = true;
    final completed = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const GameScreen()));
    if (!mounted) return;
    _launching = false;
    if (completed == true) _hasFragment = true;
    _change(_Page.menu);
    await _loadProgress();
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final key = e.logicalKey;
    if (key == LogicalKeyboardKey.escape && _page != _Page.menu) {
      _change(_Page.menu);
      return KeyEventResult.handled;
    }
    if (_page == _Page.menu &&
        (key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.arrowDown)) {
      final direction = key == LogicalKeyboardKey.arrowUp ? -1 : 1;
      setState(() {
        do {
          _selection = (_selection + direction) % 4;
        } while (_selection == 1 && !_hasFragment);
      });
      return KeyEventResult.handled;
    }
    if (key != LogicalKeyboardKey.enter &&
        key != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    switch (_page) {
      case _Page.menu:
        _menuActions[_selection]?.call();
      case _Page.story:
        _advanceStory();
      case _Page.chapter:
        _play();
      case _Page.controls:
      case _Page.archive:
        _change(_Page.menu);
    }
    return KeyEventResult.handled;
  }

  List<VoidCallback?> get _menuActions => [
    _start,
    _hasFragment ? () => _change(_Page.archive) : null,
    () => _change(_Page.controls),
    () => Navigator.of(context).maybePop(),
  ];

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return Scaffold(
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
                              _Page.archive => _panel(
                                'GRAN RECETA',
                                const Text(
                                  'Fragmento I · Valle de hamburguesas\nCapítulo II en preparación',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: campaignCream,
                                    height: 1.6,
                                  ),
                                ),
                                [
                                  CampaignButton(
                                    'REJUGAR VALLE',
                                    () => _change(_Page.chapter),
                                  ),
                                  CampaignButton(
                                    'MENÚ',
                                    () => _change(_Page.menu),
                                  ),
                                ],
                              ),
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
        width: 214,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, label) in [
              'START',
              'CONTINUAR',
              'CONTROLES',
              'SALIR',
            ].indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: CampaignButton(
                  label,
                  _menuActions[i],
                  selected: i == _selection,
                  onHover: (hover) {
                    if (hover && _menuActions[i] != null) {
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
    [CampaignButton('ENTRAR AL VALLE', _play, selected: true)],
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
