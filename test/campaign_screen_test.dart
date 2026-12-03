import 'package:crav_chicken_mobile/game/campaign_screen.dart';
import 'package:crav_chicken_mobile/game/game_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('menú y prólogo abren el capítulo solo al confirmar', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: CampaignScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(find.bySemanticsLabel('POLLO EN FUGA'), findsOneWidget);
      expect(find.byType(GameScreen), findsNothing);

      for (final label in [
        'PRÓLOGO 01/03',
        'PRÓLOGO 02/03',
        'PRÓLOGO 03/03',
        'CAPÍTULO I',
      ]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(find.bySemanticsLabel(label), findsOneWidget);
        expect(find.byType(GameScreen), findsNothing);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(GameScreen), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'Continuar muestra el fragmento guardado sin desbloquear el capítulo II',
    (tester) async {
      const channel = MethodChannel('crav_chicken/endless_record');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'readValleyFragment' ? true : null,
      );
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: CampaignScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('CONTINUAR').last);
        await tester.pump();
        expect(
          find.textContaining('Fragmento I · Valle de hamburguesas'),
          findsOneWidget,
        );
        expect(find.byType(GameScreen), findsNothing);
      } finally {
        semantics.dispose();
      }
    },
  );
}
