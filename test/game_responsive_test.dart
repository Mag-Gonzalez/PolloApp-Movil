import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:crav_chicken_mobile/game/game_screen.dart';

Future<void> _loadFonts() async {
  final display = FontLoader('MouseMemoirs')
    ..addFont(rootBundle.load('assets/fonts/MouseMemoirs-Regular.ttf'));
  await display.load();

  final chunky = FontLoader('Modak')
    ..addFont(rootBundle.load('assets/fonts/Modak-Regular.ttf'));
  await chunky.load();
}

void main() {
  const sizes = <Size>[
    Size(320, 568),
    Size(360, 800),
    Size(390, 844),
    Size(414, 896),
    Size(700, 900),
    Size(1024, 768),
    Size(1440, 900),
  ];

  setUpAll(_loadFonts);

  for (final size in sizes) {
    testWidgets(
      'juego sin overflow en ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: GameScreen()));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        expect(
          tester.takeException(),
          isNull,
          reason:
              'La pantalla del juego no debe desbordarse a '
              '${size.width}x${size.height}',
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 100));
      },
    );
  }
}
