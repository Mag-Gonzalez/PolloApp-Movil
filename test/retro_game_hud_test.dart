import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/retro_game_hud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('el HUD refleja la partida y pausa el avance', (tester) async {
    final game = CravGame();
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 296, child: RetroGameHud(game: game)),
        ),
      ),
    );
    expect(tester.getSemantics(find.bySemanticsLabel('NIVEL')).value, '1');
    expect(tester.getSemantics(find.bySemanticsLabel('VIDAS')).value, '3');

    game.update(1 / 60);
    game.right = true;
    for (var i = 0; i < 20; i++) {
      game.update(1 / 60);
    }
    await tester.pump();
    final position = game.debugPlayer;
    expect(game.progress.value, greaterThan(0));
    expect(
      tester
          .getSemantics(
            find.bySemanticsLabel('Progreso hacia la siguiente ambientación'),
          )
          .value,
      '${game.progress.value} %',
    );

    await tester.tap(find.bySemanticsLabel('Pausar partida'));
    await tester.pump();
    expect(game.paused, isTrue);
    game.update(1 / 60);
    expect(game.debugPlayer, position);
    expect(find.bySemanticsLabel('Reanudar partida'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Reanudar partida'));
    await tester.pump();
    expect(game.paused, isFalse);
    game.hud.value = (score: 100, sauces: 1, lives: 2);
    await tester.pump();
    expect(tester.getSemantics(find.bySemanticsLabel('PUNTOS')).value, '100');
    expect(tester.getSemantics(find.bySemanticsLabel('SALSAS')).value, '1');
    expect(tester.getSemantics(find.bySemanticsLabel('VIDAS')).value, '2');
    await tester.pumpAndSettle();

    game.activePower.value = (power: PowerUp.legendary, seconds: 7);
    await tester.pump();
    expect(tester.getSemantics(find.bySemanticsLabel('ESCUDO')).value, '7 s');

    game.restart();
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(
            find.bySemanticsLabel('Progreso hacia la siguiente ambientación'),
          )
          .value,
      '0 %',
    );
    expect(tester.getSemantics(find.bySemanticsLabel('VIDAS')).value, '3');
    expect(find.bySemanticsLabel('ESCUDO'), findsNothing);
    semantics.dispose();
  });
}
