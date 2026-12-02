import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:crav_chicken_mobile/data/crav_data.dart';
import 'package:crav_chicken_mobile/state/cart_model.dart';
import 'package:crav_chicken_mobile/widgets/crav_text.dart';

void main() {
  group('formatCop', () {
    test('agrega separador de miles y sufijo COP', () {
      expect(formatCop(890), r'$890 COP');
      expect(formatCop(28900), r'$28.900 COP');
      expect(formatCop(42900), r'$42.900 COP');
      expect(formatCop(1234567), r'$1.234.567 COP');
    });
  });

  group('CartModel', () {
    test('arranca con un sándwich y calcula el total con envío', () {
      final cart = CartModel();
      expect(cart.quantityOf('sandwich'), 1);
      expect(cart.totalItems, 1);
      expect(cart.subtotal, 28900);
      expect(cart.total, 28900 + 4500);
      cart.dispose();
    });

    test('cambia cantidades y elimina productos al llegar a cero', () {
      final cart = CartModel();
      cart.changeQuantity('alitas', 2);
      expect(cart.quantityOf('alitas'), 2);
      expect(cart.totalItems, 3);

      cart.changeQuantity('alitas', -2);
      expect(cart.quantityOf('alitas'), 0);
      expect(cart.quantities.containsKey('alitas'), isFalse);

      cart.changeQuantity('sandwich', -5);
      expect(cart.totalItems, 0);
      expect(cart.total, 0);
      cart.dispose();
    });

    test('reset vuelve al estado inicial', () {
      final cart = CartModel();
      cart.changeQuantity('combo', 3);
      cart.reset();
      expect(cart.quantities, {'sandwich': 1});
      cart.dispose();
    });
  });

  testWidgets('StrokedText pinta el texto con semántica accesible', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StrokedText(
              'Crunch',
              style: const TextStyle(fontSize: 48),
              strokeColor: Colors.black,
              strokeWidth: 4,
              fillColor: Colors.red,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Crunch'), findsNWidgets(2));
    expect(find.bySemanticsLabel('Crunch'), findsOneWidget);
  });
}
