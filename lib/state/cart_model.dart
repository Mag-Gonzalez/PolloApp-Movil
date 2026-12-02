import 'package:material_ui/material_ui.dart';

import '../data/crav_data.dart';

/// Carrito compartido entre el header y el bottom sheet de pedido.
class CartModel extends ChangeNotifier {
  CartModel({this.deliveryFee = 4500});

  final int deliveryFee;

  final Map<String, int> _quantities = {'sandwich': 1};

  Map<String, int> get quantities => Map.unmodifiable(_quantities);

  int quantityOf(String id) => _quantities[id] ?? 0;

  int get totalItems =>
      _quantities.values.fold(0, (sum, quantity) => sum + quantity);

  int get subtotal => orderProducts.fold(
    0,
    (sum, product) => sum + quantityOf(product.id) * product.price,
  );

  int get total => subtotal == 0 ? 0 : subtotal + deliveryFee;

  void changeQuantity(String id, int delta) {
    final next = (quantityOf(id) + delta).clamp(0, 99);
    if (next == 0) {
      _quantities.remove(id);
    } else {
      _quantities[id] = next;
    }
    notifyListeners();
  }

  void reset() {
    _quantities
      ..clear()
      ..['sandwich'] = 1;
    notifyListeners();
  }
}
