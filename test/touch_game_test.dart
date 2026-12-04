import 'package:crav_chicken_mobile/game/campaign_screen.dart';
import 'package:crav_chicken_mobile/game/campaign_ui.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/game_screen.dart';
import 'package:crav_chicken_mobile/game/touch_controls.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('multitouch, cancelación, pausa, rotación y fin de partida', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(568, 280);
    tester.view.padding = const FakeViewPadding(
      left: 28,
      right: 24,
      bottom: 12,
    );
    addTearDown(tester.view.reset);

    late CravGame game;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(home: GameScreen(practice: true)),
      );
      game = tester
          .widget<GameWidget<CravGame>>(find.byType(GameWidget<CravGame>))
          .game!;
      await game.loaded.timeout(const Duration(seconds: 10));
    });
    await tester.pump();
    final frame = tester.getRect(find.byType(GameWidget<CravGame>));
    final rightButton = find.bySemanticsLabel('Derecha');
    final jumpButton = find.bySemanticsLabel('Saltar');
    final crouchButton = find.bySemanticsLabel('Agacharse');
    final pauseButton = find.bySemanticsLabel('Pausar partida');
    expect(frame.left, greaterThanOrEqualTo(28));
    expect(frame.bottom, lessThanOrEqualTo(268));
    expect(tester.getRect(rightButton).width, greaterThanOrEqualTo(48));
    expect(frame.contains(tester.getCenter(pauseButton)), isTrue);

    final start = game.debugPlayer;
    final right = await tester.startGesture(
      tester.getCenter(rightButton),
      pointer: 1,
    );
    final jump = await tester.startGesture(
      tester.getCenter(jumpButton),
      pointer: 2,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.debugPlayer.left, greaterThan(start.left));
    expect(game.debugPlayer.bottom, lessThan(start.bottom));
    await jump.up();
    expect(game.right, isTrue);
    await right.moveBy(const Offset(0, -100));
    await right.up();
    expect(game.right, isFalse);

    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final creepStart = game.debugPlayer.left;
    final crouch = await tester.startGesture(
      tester.getCenter(crouchButton),
      pointer: 3,
    );
    final creep = await tester.startGesture(
      tester.getCenter(rightButton),
      pointer: 4,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.debugCrouched, isTrue);
    expect(game.debugPlayer.left, greaterThan(creepStart));
    await crouch.cancel();
    expect(game.crouch, isFalse);
    expect(game.right, isTrue);

    await tester.tap(pauseButton, pointer: 5);
    await tester.pump();
    expect(game.playerPaused.value, isTrue);
    expect(game.right, isFalse);
    expect(find.byType(TouchControls), findsNothing);
    await creep.up();
    await tester.tap(find.bySemanticsLabel('CONTINUAR'));
    await tester.pump();
    expect(game.right, isFalse);

    final leftButton = find.bySemanticsLabel('Izquierda');
    final left = await tester.startGesture(
      tester.getCenter(leftButton),
      pointer: 6,
    );
    expect(game.left, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(game.left, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await left.up();

    final turning = await tester.startGesture(
      tester.getCenter(rightButton),
      pointer: 7,
    );
    tester.view.physicalSize = const Size(280, 568);
    await tester.pump();
    expect(find.text('Usa la posición horizontal para jugar.'), findsOneWidget);
    expect(find.byType(TouchControls), findsNothing);
    expect(game.right, isFalse);
    final rotated = game.debugPlayer;
    await tester.pump(const Duration(seconds: 1));
    expect(game.debugPlayer, rotated);
    await turning.up();
    tester.view.physicalSize = const Size(568, 280);
    await tester.pump();
    expect(find.byType(TouchControls), findsOneWidget);
    tester.view.physicalSize = const Size(568, 240);
    await tester.pump();
    expect(
      tester.getRect(rightButton).right,
      lessThan(tester.getRect(crouchButton).left),
    );
    expect(
      tester.getRect(pauseButton).bottom,
      lessThan(tester.getRect(jumpButton).top),
    );
    game.hud.value = (score: 0, sauces: 0, lives: 0);
    game.showResult.value = true;
    await tester.pump();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CampaignHeading && widget.text == 'FIN DE LA PARTIDA',
      ),
      findsOneWidget,
    );
    expect(find.byType(TouchControls), findsNothing);
    game.chapterComplete = true;
    game.hud.value = (score: 0, sauces: 0, lives: 3);
    game.showResult.value = false;
    await tester.pump();
    game.showResult.value = true;
    await tester.pump();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CampaignHeading && widget.text == 'CAPÍTULO COMPLETADO',
      ),
      findsOneWidget,
    );
    expect(find.byType(TouchControls), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android solicita horizontal y restaura al salir del juego', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final messenger = tester.binding.defaultBinaryMessenger;
    final orientations = <Object?>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') {
        orientations.add(call.arguments);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(const MaterialApp(home: CampaignScreen()));
    expect(find.byType(TouchControls), findsNothing);
    expect(orientations, [
      ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
    ]);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(orientations.last, isEmpty);
  });

  testWidgets('PC conserva teclado y limpia el movimiento al pausar', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await tester.pumpWidget(
      const MaterialApp(home: GameScreen(practice: true)),
    );
    await tester.pump();
    final game = tester
        .widget<GameWidget<CravGame>>(find.byType(GameWidget<CravGame>))
        .game!;
    expect(find.byType(TouchControls), findsNothing);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
    expect(game.keys, contains(LogicalKeyboardKey.keyD));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(game.playerPaused.value, isTrue);
    expect(game.keys, isEmpty);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    expect(game.playerPaused.value, isFalse);
  });
}
