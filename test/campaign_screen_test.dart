import 'package:crav_chicken_mobile/game/campaign_screen.dart';
import 'package:crav_chicken_mobile/game/game_screen.dart';
import 'package:crav_chicken_mobile/game/game_chapter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('menú y prólogo abren el capítulo solo al confirmar', (
    tester,
  ) async {
    const channel = MethodChannel('crav_chicken/endless_record');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => null);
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
    'Continuar abre la historia y carga el Jardín con el Valle completado',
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
          find.bySemanticsLabel('RAÍCES DE LA CORRUPCIÓN'),
          findsOneWidget,
        );
        expect(find.byType(GameScreen), findsNothing);
        await tester.tap(find.bySemanticsLabel('CONTINUAR AVENTURA').last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          tester.widget<GameScreen>(find.byType(GameScreen)).chapter,
          GameChapter.forest,
        );
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('el selector muestra 2/3 y START confirma el reinicio', (
    tester,
  ) async {
    const channel = MethodChannel('crav_chicken/endless_record');
    final messenger = tester.binding.defaultBinaryMessenger;
    var saved = true;
    var resets = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'resetCampaign') {
        resets++;
        saved = false;
        return null;
      }
      return call.method == 'readChapterStats' ? null : saved;
    });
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
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('SELECCIONAR NIVEL').last);
      await tester.pumpAndSettle();
      expect(find.text('FRAGMENTOS: 2/3'), findsOneWidget);
      expect(find.text('COMPLETADO'), findsNWidgets(2));
      expect(find.text('DISPONIBLE'), findsOneWidget);
      await tester.tap(find.text('[03] COCINA PROHIBIDA'));
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsNothing);

      expect(
        find.bySemanticsLabel('CAPÍTULO III — EL ÚLTIMO INGREDIENTE'),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('START').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('CANCELAR'));
      await tester.pumpAndSettle();
      expect(resets, 0);

      await tester.tap(find.bySemanticsLabel('START').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('NUEVA AVENTURA'));
      await tester.pumpAndSettle();
      expect(resets, 1);
      expect(find.bySemanticsLabel('PRÓLOGO 01/03'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('SELECCIONAR NIVEL').last);
      await tester.pumpAndSettle();
      expect(find.text('FRAGMENTOS: 0/3'), findsOneWidget);
      expect(find.text('BLOQUEADO'), findsNWidgets(2));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('Desarrollo abre la Cocina sin fragmentos guardados', (
    tester,
  ) async {
    const channel = MethodChannel('crav_chicken/endless_record');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => null);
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
      await tester.pumpAndSettle();
      final development = find.bySemanticsLabel('DESARROLLO').last;
      await tester.ensureVisible(development);
      await tester.tap(development);
      await tester.pumpAndSettle();
      expect(find.text('BLOQUEADO'), findsNothing);

      await tester.tap(find.text('[03] COCINA PROHIBIDA'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final game = tester.widget<GameScreen>(find.byType(GameScreen));
      expect(game.chapter, GameChapter.kitchen);
      expect(game.practice, isTrue);
    } finally {
      semantics.dispose();
    }
  });
}
