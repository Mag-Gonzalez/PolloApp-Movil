import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/crav_data.dart';
import '../state/cart_model.dart';
import '../theme/crav_theme.dart';
import 'crav_buttons.dart';
import 'crav_text.dart';
import 'food_image.dart';
import 'responsive.dart';

Future<void> showOrderSheet(BuildContext context, CartModel cart) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: false,
    backgroundColor: Colors.transparent,
    barrierColor: CravColors.crav.withValues(alpha: 0.62),
    builder: (context) => OrderSheet(cart: cart),
  );
}

class OrderSheet extends StatefulWidget {
  const OrderSheet({super.key, required this.cart});

  final CartModel cart;

  @override
  State<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<OrderSheet> {
  static const _titles = [
    'Elige tu crunch',
    'Resumen y entrega',
    'Checkout Wompi',
    '¡Pago aprobado!',
  ];
  static const _steps = [
    '01 · MENÚ',
    '02 · ENTREGA',
    '03 · WOMPI',
    '04 · LISTO',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _emailController = TextEditingController();

  int _step = 0;
  String _sauce = sauces.first;
  String _method = 'card';
  String _orderCode = 'CRV-1997';
  String _txId = '118492-176461-99402';
  String? _error;
  bool _processing = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _close() {
    if (_processing) return;
    if (_step == 3) widget.cart.reset();
    Navigator.of(context).pop();
  }

  void _goToStep(int step) {
    if (_processing) return;
    setState(() {
      _step = step;
      _error = null;
    });
  }

  void _submitCheckout() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      setState(
        () => _error = 'Completa nombre, teléfono y dirección de entrega.',
      );
      return;
    }
    setState(() {
      _error = null;
      _orderCode = 'CRV-${1000 + math.Random().nextInt(9000)}';
      _step = 2;
    });
  }

  Future<void> _pay() async {
    if (_processing) return;
    setState(() => _processing = true);
    await Future<void>.delayed(const Duration(milliseconds: 1250));
    if (!mounted) return;
    setState(() {
      _processing = false;
      _txId = '118492-176461-${10000 + math.Random().nextInt(89999)}';
      _step = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final available = media.size.height - keyboard;
    final sheetHeight = math.min(media.size.height * 0.92, available);

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: sheetHeight,
        child: Material(
          color: CravColors.beige,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                _SheetHeader(
                  title: _titles[_step],
                  onClose: _processing ? null : _close,
                ),
                _StepsBar(current: _step, labels: _steps),
                Divider(
                  color: CravColors.crav.withValues(alpha: 0.16),
                  height: 1,
                ),
                Expanded(
                  child: switch (_step) {
                    0 => _MenuStep(
                      cart: widget.cart,
                      sauce: _sauce,
                      onSauce: (value) => setState(() => _sauce = value),
                    ),
                    1 => _CheckoutStep(
                      cart: widget.cart,
                      sauce: _sauce,
                      formKey: _formKey,
                      nameController: _nameController,
                      phoneController: _phoneController,
                      addressController: _addressController,
                      emailController: _emailController,
                      error: _error,
                      onBack: () => _goToStep(0),
                    ),
                    2 => _WompiStep(
                      cart: widget.cart,
                      orderCode: _orderCode,
                      method: _method,
                      processing: _processing,
                      onMethod: (value) => setState(() => _method = value),
                      onBack: () => _goToStep(1),
                    ),
                    _ => _SuccessStep(
                      cart: widget.cart,
                      sauce: _sauce,
                      orderCode: _orderCode,
                      txId: _txId,
                      method: _method,
                      address: _addressController.text,
                      onClose: _close,
                    ),
                  },
                ),
                if (_step != 3)
                  _SheetFooter(
                    cart: widget.cart,
                    step: _step,
                    processing: _processing,
                    onContinue: switch (_step) {
                      0 =>
                        widget.cart.totalItems == 0 ? null : () => _goToStep(1),
                      1 => _submitCheckout,
                      _ => _pay,
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, required this.onClose});

  final String title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
      child: Row(
        children: [
          Transform.rotate(
            angle: -0.12,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: CravColors.mustard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: CravColors.crav, width: 2),
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                color: CravColors.crav,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CRAV CHICKEN · EST. 1997',
                  style: CravTextStyles.display.copyWith(
                    fontSize: 10.5,
                    color: CravColors.crav.withValues(alpha: 0.62),
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  title,
                  style: CravTextStyles.display.copyWith(
                    fontSize: context.isCompact ? 25 : 28,
                    height: 0.9,
                    color: CravColors.ink,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClose,
            tooltip: 'Cerrar menú de pedido',
            icon: const Icon(Icons.close),
            color: CravColors.crav,
            style: IconButton.styleFrom(
              backgroundColor: CravColors.cream,
              side: const BorderSide(color: CravColors.crav, width: 1.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepsBar extends StatelessWidget {
  const _StepsBar({required this.current, required this.labels});

  final int current;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: current == i ? CravColors.red : CravColors.cream,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: current == i
                        ? CravColors.red
                        : CravColors.crav.withValues(alpha: 0.2),
                  ),
                ),
                child: Text(
                  labels[i],
                  style: CravTextStyles.label.copyWith(
                    fontSize: 10,
                    color: current == i ? CravColors.beige : CravColors.crav,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: child,
        ),
      ),
    );
  }
}

class _MenuStep extends StatelessWidget {
  const _MenuStep({
    required this.cart,
    required this.sauce,
    required this.onSauce,
  });

  final CartModel cart;
  final String sauce;
  final ValueChanged<String> onSauce;

  @override
  Widget build(BuildContext context) {
    return _SheetScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ProductGrid(cart: cart),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CravColors.cream.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: CravColors.crav.withValues(alpha: 0.16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      size: 15,
                      color: CravColors.red,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'SALSA INCLUIDA APARTE',
                      style: CravTextStyles.label.copyWith(
                        fontSize: 12,
                        color: CravColors.crav,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in sauces)
                      _SauceChip(
                        label: option,
                        selected: option == sauce,
                        onTap: () => onSauce(option),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({required this.cart});

  final CartModel cart;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 620;
        if (!twoColumns) {
          return Column(
            children: [
              for (var i = 0; i < orderProducts.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _ProductCard(product: orderProducts[i], cart: cart),
              ],
            ],
          );
        }

        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final product in orderProducts)
              SizedBox(
                width: width,
                child: _ProductCard(product: product, cart: cart),
              ),
          ],
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.cart});

  final OrderProduct product;
  final CartModel cart;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: cart,
      builder: (context, _) {
        final quantity = cart.quantityOf(product.id);
        final foreground = product.foreground;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: product.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: CravColors.crav, width: 2.4),
            boxShadow: hardShadow(dx: 4, dy: 4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: foreground.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: foreground.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.local_fire_department,
                          size: 12,
                          color: foreground,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          product.tag.toUpperCase(),
                          style: CravTextStyles.label.copyWith(
                            fontSize: 9.5,
                            color: foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    formatCop(product.price),
                    style: CravTextStyles.display.copyWith(
                      fontSize: 14.5,
                      color: foreground,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 128,
                child: FoodImage(
                  asset: product.image,
                  radius: 12,
                  semanticLabel: product.name,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                product.name,
                style: CravTextStyles.display.copyWith(
                  fontSize: 22,
                  height: 0.9,
                  color: foreground,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                product.detail,
                style: CravTextStyles.body.copyWith(
                  fontSize: 13,
                  height: 1.15,
                  color: foreground.withValues(alpha: 0.82),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: quantity == 0
                    ? _AddButton(
                        foreground: foreground,
                        background: product.background,
                        onTap: () => cart.changeQuantity(product.id, 1),
                      )
                    : _QuantityControl(
                        quantity: quantity,
                        foreground: foreground,
                        background: product.background,
                        onRemove: () => cart.changeQuantity(product.id, -1),
                        onAdd: () => cart.changeQuantity(product.id, 1),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.foreground,
    required this.background,
    required this.onTap,
  });

  final Color foreground;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Añadir producto',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: foreground,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: CravColors.crav, width: 1.6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add, size: 16, color: background),
              const SizedBox(width: 4),
              Text(
                'AÑADIR',
                style: CravTextStyles.label.copyWith(
                  fontSize: 11,
                  color: background,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({
    required this.quantity,
    required this.foreground,
    required this.background,
    required this.onRemove,
    required this.onAdd,
  });

  final int quantity;
  final Color foreground;
  final Color background;
  final VoidCallback onRemove;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: foreground.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QtyButton(
            icon: Icons.remove,
            color: foreground,
            onTap: onRemove,
            label: 'Quitar uno',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '$quantity',
              style: CravTextStyles.display.copyWith(
                fontSize: 17,
                color: foreground,
              ),
            ),
          ),
          _QtyButton(
            icon: Icons.add,
            color: foreground,
            onTap: onAdd,
            label: 'Añadir uno',
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({
    required this.icon,
    required this.color,
    required this.onTap,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 32,
          child: Icon(icon, size: 17, color: color),
        ),
      ),
    );
  }
}

class _SauceChip extends StatelessWidget {
  const _SauceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? CravColors.red : CravColors.cream,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected
                  ? CravColors.crav
                  : CravColors.crav.withValues(alpha: 0.22),
              width: selected ? 2 : 1.2,
            ),
          ),
          child: Text(
            label.toUpperCase(),
            style: CravTextStyles.label.copyWith(
              fontSize: 11,
              color: selected ? Colors.white : CravColors.crav,
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutStep extends StatelessWidget {
  const _CheckoutStep({
    required this.cart,
    required this.sauce,
    required this.formKey,
    required this.nameController,
    required this.phoneController,
    required this.addressController,
    required this.emailController,
    required this.error,
    required this.onBack,
  });

  final CartModel cart;
  final String sauce;
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final TextEditingController emailController;
  final String? error;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return _SheetScaffold(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BackLink(label: 'Volver al menú', onTap: onBack),
            const SizedBox(height: 12),
            _MiniSummary(cart: cart, sauce: sauce),
            const SizedBox(height: 20),
            Row(
              children: [
                const Icon(
                  Icons.delivery_dining,
                  size: 18,
                  color: CravColors.crav,
                ),
                const SizedBox(width: 6),
                Text(
                  'DATOS DE ENTREGA',
                  style: CravTextStyles.label.copyWith(
                    fontSize: 14,
                    color: CravColors.crav,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns = constraints.maxWidth >= 620;
                final fields = [
                  _SheetField(
                    controller: nameController,
                    label: 'Nombre completo',
                    hint: 'Ej. Laura García',
                    validator: _requiredValidator('el nombre'),
                    textInputAction: TextInputAction.next,
                  ),
                  _SheetField(
                    controller: phoneController,
                    label: 'Teléfono',
                    hint: '300 123 4567',
                    keyboardType: TextInputType.phone,
                    validator: _requiredValidator('el teléfono'),
                    textInputAction: TextInputAction.next,
                  ),
                  _SheetField(
                    controller: addressController,
                    label: 'Dirección de entrega',
                    hint: 'Calle 85 # 12-40, Apto 302',
                    validator: _requiredValidator('la dirección'),
                    textInputAction: TextInputAction.next,
                  ),
                  _SheetField(
                    controller: emailController,
                    label: 'Correo (recibo Wompi)',
                    hint: 'laura@correo.com',
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      if (!value.contains('@') || !value.contains('.')) {
                        return 'Escribe un correo válido.';
                      }
                      return null;
                    },
                    textInputAction: TextInputAction.done,
                  ),
                ];

                if (!twoColumns) {
                  return Column(
                    children: [
                      for (var i = 0; i < fields.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        fields[i],
                      ],
                    ],
                  );
                }

                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: fields[0]),
                        const SizedBox(width: 12),
                        Expanded(child: fields[1]),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: fields[2]),
                        const SizedBox(width: 12),
                        Expanded(child: fields[3]),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: CravColors.mustard.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: CravColors.mustardDark.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6D2C91),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'wompi',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Bancolombia · Pasarela segura',
                        style: CravTextStyles.body.copyWith(
                          fontSize: 12,
                          color: CravColors.crav.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Acepta tarjetas Visa/Mastercard, PSE, Nequi y Botón Bancolombia con cifrado TLS.',
                    style: CravTextStyles.body.copyWith(
                      fontSize: 12.5,
                      color: CravColors.crav.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CravColors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: CravColors.red.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  error!,
                  style: CravTextStyles.body.copyWith(
                    fontSize: 13,
                    color: CravColors.red,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  FormFieldValidator<String> _requiredValidator(String field) {
    return (value) {
      if (value == null || value.trim().isEmpty) {
        return 'Escribe $field.';
      }
      return null;
    };
  }
}

class _MiniSummary extends StatelessWidget {
  const _MiniSummary({required this.cart, required this.sauce});

  final CartModel cart;
  final String sauce;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (final product in orderProducts) {
      final quantity = cart.quantityOf(product.id);
      if (quantity == 0) continue;
      rows.add(
        _SummaryRow(
          label: '$quantity× ${product.name}',
          value: formatCop(product.price * quantity),
        ),
      );
    }
    rows.add(_SummaryRow(label: 'Salsa ($sauce)', value: 'Gratis'));
    rows.add(
      _SummaryRow(
        label: 'Envío térmico (25–30 min)',
        value: formatCop(cart.deliveryFee),
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CravColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CravColors.crav.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          ...rows,
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: CravColors.crav.withValues(alpha: 0.14)),
          ),
          _SummaryRow(
            label: 'TOTAL',
            value: formatCop(cart.total),
            emphasize: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: (emphasize ? CravTextStyles.label : CravTextStyles.body)
                  .copyWith(
                    fontSize: emphasize ? 13 : 12.5,
                    color: emphasize ? CravColors.crav : CravColors.ink,
                  ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            value,
            style: CravTextStyles.display.copyWith(
              fontSize: emphasize ? 17 : 13,
              color: emphasize ? CravColors.red : CravColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
    this.validator,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final FormFieldValidator<String>? validator;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      textInputAction: textInputAction,
      style: CravTextStyles.body.copyWith(fontSize: 14, color: CravColors.ink),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
      ),
    );
  }
}

class _BackLink extends StatelessWidget {
  const _BackLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.arrow_back, size: 15, color: CravColors.crav),
            const SizedBox(width: 5),
            Text(
              label.toUpperCase(),
              style: CravTextStyles.display.copyWith(
                fontSize: 12,
                color: CravColors.crav,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WompiStep extends StatelessWidget {
  const _WompiStep({
    required this.cart,
    required this.orderCode,
    required this.method,
    required this.processing,
    required this.onMethod,
    required this.onBack,
  });

  final CartModel cart;
  final String orderCode;
  final String method;
  final bool processing;
  final ValueChanged<String> onMethod;
  final VoidCallback onBack;

  static const _methods = [
    (
      'card',
      'Tarjeta crédito / débito',
      'Visa, Mastercard, Amex',
      Icons.credit_card,
    ),
    ('nequi', 'Nequi', 'Pago inmediato desde tu celular', Icons.phone_iphone),
    ('pse', 'PSE', 'Débito desde cualquier banco', Icons.account_balance),
    (
      'bancolombia',
      'Botón Bancolombia',
      'Transferencia directa segura',
      Icons.verified_user_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _SheetScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BackLink(label: 'Volver a entrega', onTap: onBack),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CravColors.cream,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: CravColors.crav.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6D2C91),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        'wompi',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'REF. $orderCode · CRAV CHICKEN',
                        style: CravTextStyles.body.copyWith(
                          fontSize: 12,
                          color: CravColors.crav.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CravColors.beige,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'TOTAL A PAGAR',
                        style: CravTextStyles.label.copyWith(
                          fontSize: 12,
                          color: CravColors.crav,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatCop(cart.total),
                        style: CravTextStyles.display.copyWith(
                          fontSize: 21,
                          color: CravColors.red,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'SELECCIONA TU MEDIO DE PAGO EN WOMPI:',
                  style: CravTextStyles.label.copyWith(
                    fontSize: 11.5,
                    color: CravColors.crav.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 10),
                for (final item in _methods) ...[
                  _WompiMethod(
                    label: item.$2,
                    hint: item.$3,
                    icon: item.$4,
                    selected: method == item.$1,
                    enabled: !processing,
                    onTap: () => onMethod(item.$1),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WompiMethod extends StatelessWidget {
  const _WompiMethod({
    required this.label,
    required this.hint,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final String hint;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected
                ? CravColors.red.withValues(alpha: 0.08)
                : CravColors.beige.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? CravColors.red
                  : CravColors.crav.withValues(alpha: 0.16),
              width: selected ? 2 : 1.2,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: selected ? CravColors.red : CravColors.cream,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: selected ? Colors.white : CravColors.crav,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: CravTextStyles.display.copyWith(
                        fontSize: 15,
                        color: CravColors.ink,
                      ),
                    ),
                    Text(
                      hint,
                      style: CravTextStyles.body.copyWith(
                        fontSize: 11.5,
                        color: CravColors.ink.withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle, size: 18, color: CravColors.red),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuccessStep extends StatelessWidget {
  const _SuccessStep({
    required this.cart,
    required this.sauce,
    required this.orderCode,
    required this.txId,
    required this.method,
    required this.address,
    required this.onClose,
  });

  final CartModel cart;
  final String sauce;
  final String orderCode;
  final String txId;
  final String method;
  final String address;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final methodLabel = switch (method) {
      'nequi' => 'Nequi',
      'pse' => 'PSE',
      'bancolombia' => 'Botón Bancolombia',
      _ => 'Tarjeta crédito / débito',
    };

    return _SheetScaffold(
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: CravColors.leaf.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline,
              size: 42,
              color: CravColors.leaf,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: CravColors.crav,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              'PEDIDO #$orderCode · APROBADO POR WOMPI',
              style: CravTextStyles.label.copyWith(
                fontSize: 10,
                color: CravColors.beige,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '¡Tu pollo ya está en la freidora!',
            textAlign: TextAlign.center,
            style: CravTextStyles.display.copyWith(
              fontSize: 32,
              height: 0.9,
              color: CravColors.red,
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Text.rich(
              TextSpan(
                style: CravTextStyles.body.copyWith(
                  fontSize: 15,
                  height: 1.25,
                  color: CravColors.ink.withValues(alpha: 0.85),
                ),
                children: [
                  const TextSpan(text: 'Lo enviamos a '),
                  TextSpan(
                    text: address,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: ' en '),
                  const TextSpan(
                    text: '25–30 min',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: ' con pack térmico y salsa '),
                  TextSpan(
                    text: sauce,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CravColors.cream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: CravColors.crav.withValues(alpha: 0.16),
              ),
            ),
            child: Column(
              children: [
                _SummaryRow(
                  label: 'Total abonado',
                  value: formatCop(cart.total),
                  emphasize: true,
                ),
                _SummaryRow(label: 'Medio Wompi', value: methodLabel),
                _SummaryRow(label: 'ID Transacción', value: txId),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: CravButton(
              label: 'Seguir en CRAV CHICKEN',
              icon: Icons.set_meal,
              fontSize: 18,
              expand: true,
              onPressed: onClose,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetFooter extends StatelessWidget {
  const _SheetFooter({
    required this.cart,
    required this.step,
    required this.processing,
    required this.onContinue,
  });

  final CartModel cart;
  final int step;
  final bool processing;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final label = switch (step) {
      0 => 'Continuar al pago',
      1 => 'Pagar con Wompi',
      _ =>
        processing
            ? 'Autorizando en Wompi...'
            : 'Pagar ${formatCop(cart.total)}',
    };
    final icon = switch (step) {
      0 => Icons.credit_card,
      1 => Icons.lock_outline,
      _ => Icons.verified_user_outlined,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      decoration: BoxDecoration(
        color: CravColors.beige,
        border: Border(
          top: BorderSide(color: CravColors.crav.withValues(alpha: 0.16)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                step == 0 ? '${cart.totalItems} productos' : 'Total a pagar',
                style: CravTextStyles.body.copyWith(
                  fontSize: 13,
                  color: CravColors.ink.withValues(alpha: 0.7),
                ),
              ),
              const Spacer(),
              Text(
                formatCop(step == 0 ? cart.subtotal : cart.total),
                style: CravTextStyles.display.copyWith(
                  fontSize: 20,
                  color: CravColors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: CravButton(
              label: label,
              icon: processing ? null : icon,
              fontSize: 18,
              expand: true,
              enabled: onContinue != null && !processing,
              background: processing ? CravColors.crav : CravColors.red,
              onPressed: onContinue ?? () {},
            ),
          ),
        ],
      ),
    );
  }
}
