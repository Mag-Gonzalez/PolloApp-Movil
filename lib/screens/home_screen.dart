import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/crav_data.dart';
import '../game/campaign_screen.dart';
import '../game/game_audio.dart';
import '../game/game_audio_cues.dart';
import '../sections/cta_section.dart';
import '../sections/hero_section.dart';
import '../sections/ingredients_section.dart';
import '../sections/menu_section.dart';
import '../sections/sandwich_section.dart';
import '../sections/site_footer.dart';
import '../sections/travel_section.dart';
import '../state/cart_model.dart';
import '../theme/crav_theme.dart';
import '../widgets/order_sheet.dart';
import '../widgets/site_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CartModel _cart = CartModel();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final GlobalKey _heroKey = GlobalKey();
  final GlobalKey _menuKey = GlobalKey();
  final GlobalKey _spicesKey = GlobalKey();
  final GlobalKey _takeawayKey = GlobalKey();
  final GlobalKey _layersKey = GlobalKey();
  final GlobalKey _ctaKey = GlobalKey();
  final GlobalKey _contactKey = GlobalKey();
  final GlobalKey _routeKey = GlobalKey();

  final ValueNotifier<double> _routeProgress = ValueNotifier<double>(0);

  bool _walkFacingRight = true;
  bool _heroActive = true;
  bool _layersActive = false;
  bool _ctaActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncVisibility();
      _updateRouteProgress();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateRouteProgress());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _cart.dispose();
    _routeProgress.dispose();
    super.dispose();
  }

  GlobalKey _keyFor(CravSection section) {
    return switch (section) {
      CravSection.hero => _heroKey,
      CravSection.menu => _menuKey,
      CravSection.spices => _spicesKey,
      CravSection.takeaway => _takeawayKey,
      CravSection.layers => _layersKey,
      CravSection.contact => _contactKey,
    };
  }

  void _navigate(CravSection section) {
    final targetContext = _keyFor(section).currentContext;
    if (targetContext == null) return;
    final renderObject = targetContext.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) return;
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    final target =
        position.pixels +
        renderObject.localToGlobal(Offset.zero).dy -
        cravHeaderHeight(context) -
        6;
    final clamped = target.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    _scrollController.animateTo(
      clamped,
      duration: const Duration(milliseconds: 620),
      curve: Curves.easeOutCubic,
    );
  }

  void _openOrder() {
    showOrderSheet(context, _cart);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0;
      if (delta > 1 && !_walkFacingRight) {
        setState(() => _walkFacingRight = true);
      } else if (delta < -1 && _walkFacingRight) {
        setState(() => _walkFacingRight = false);
      }
      _syncVisibility();
      _updateRouteProgress();
    }
    return false;
  }

  /// El avión recorre la curva mientras la ruta está visible.
  void _updateRouteProgress() {
    if (!mounted) return;
    final renderObject = _routeKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) return;
    final viewport = MediaQuery.sizeOf(context).height;
    final top = renderObject.localToGlobal(Offset.zero).dy;
    if (viewport <= 0) return;
    final travel = renderObject.size.height + viewport * 0.36;
    _routeProgress.value = ((viewport * 0.68 - top) / travel).clamp(0.0, 1.0);
  }

  void _syncVisibility() {
    if (!mounted) return;
    final hero = _isVisible(_heroKey, buffer: 0.15);
    final layers = _isVisible(_layersKey, buffer: 0.2);
    final cta = _isVisible(_ctaKey, buffer: 0.25);

    if (hero != _heroActive || layers != _layersActive || cta != _ctaActive) {
      setState(() {
        _heroActive = hero;
        _layersActive = layers;
        _ctaActive = cta;
      });
    }
  }

  bool _isVisible(GlobalKey key, {double buffer = 0.1}) {
    final renderObject = key.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) return false;
    final top = renderObject.localToGlobal(Offset.zero).dy;
    final bottom = top + renderObject.size.height;
    final viewport = MediaQuery.sizeOf(context).height;
    final margin = viewport * buffer;
    return bottom > -margin && top < viewport + margin;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: CravColors.beige,
      endDrawer: CravDrawer(
        cart: _cart,
        onNavigate: _navigate,
        onOrder: _openOrder,
      ),
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  HeroSection(
                    key: _heroKey,
                    walkFacingRight: _walkFacingRight,
                    videoActive: _heroActive,
                    onPlay: () {
                      final audio = GameAudio()..scene(GameTrack.menu);
                      unawaited(audio.open());
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CampaignScreen(audio: audio),
                        ),
                      );
                    },
                  ),
                  MenuSection(key: _menuKey, onOrder: _openOrder),
                  IngredientsSection(key: _spicesKey),
                  TravelSection(
                    key: _takeawayKey,
                    routeProgress: _routeProgress,
                    routeKey: _routeKey,
                  ),
                  SandwichSection(key: _layersKey, active: _layersActive),
                  CtaSection(
                    key: _ctaKey,
                    onOrder: _openOrder,
                    walkFacingRight: _walkFacingRight,
                    videoActive: _ctaActive,
                  ),
                  SiteFooter(
                    key: _contactKey,
                    onNavigate: _navigate,
                    onOrder: _openOrder,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SiteHeader(
              cart: _cart,
              onNavigate: _navigate,
              onOrder: _openOrder,
              onOpenMenu: () => _scaffoldKey.currentState?.openEndDrawer(),
            ),
          ),
        ],
      ),
    );
  }
}
