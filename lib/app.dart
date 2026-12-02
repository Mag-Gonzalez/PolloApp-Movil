import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'theme/crav_theme.dart';

/// Comportamiento de scroll compartido.
///
/// En web y escritorio permitimos arrastrar con el ratón además de usar la
/// rueda o el trackpad, así la one-page se siente igual que en móvil.
class CravScrollBehavior extends MaterialScrollBehavior {
  const CravScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };
}

class CravApp extends StatelessWidget {
  const CravApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CRAV CHICKEN · Pollo frito crujiente',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const CravScrollBehavior(),
      theme: buildCravTheme(),
      home: const HomeScreen(),
    );
  }
}
