import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

enum TouchAction {
  left('Izquierda', ['..X..', '.XX..', 'XXXXX', '.XX..', '..X..']),
  right('Derecha', ['..X..', '..XX.', 'XXXXX', '..XX.', '..X..']),
  crouch('Agacharse', ['..X..', '..X..', 'X.X.X', '.XXX.', '..X..']),
  jump('Saltar', ['..X..', '.XXX.', 'X.X.X', '..X..', '..X..']);

  const TouchAction(this.label, this.pixels);

  final String label;
  final List<String> pixels;
}

class TouchControls extends StatelessWidget {
  const TouchControls({
    super.key,
    required this.held,
    required this.onHold,
    required this.onRelease,
    required this.onPause,
  });

  final Set<TouchAction> held;
  final void Function(TouchAction, int) onHold;
  final ValueChanged<int> onRelease;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const inset = 6.0;
      const gap = 6.0;
      final preferredSize = (constraints.maxHeight * .23).clamp(48.0, 64.0);
      final widthLimit = (constraints.maxWidth - 2 * inset - 3 * gap) / 4;
      final heightLimit = (constraints.maxHeight - 2 * inset - gap) / 2;
      final size = math.min(preferredSize, math.min(widthLimit, heightLimit));
      if (size <= 0) return const SizedBox.shrink();
      Widget button(TouchAction action) => Semantics(
        label: action.label,
        button: true,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (event.buttons == kPrimaryButton) onHold(action, event.pointer);
          },
          onPointerUp: (event) => onRelease(event.pointer),
          onPointerCancel: (event) => onRelease(event.pointer),
          child: _ControlFace(
            size: size,
            pixels: action.pixels,
            held: held.contains(action),
          ),
        ),
      );

      return Stack(
        children: [
          Positioned(
            left: inset,
            bottom: inset,
            child: Row(
              children: [
                button(TouchAction.left),
                const SizedBox(width: gap),
                button(TouchAction.right),
              ],
            ),
          ),
          Positioned(
            right: inset,
            bottom: inset,
            child: Row(
              children: [
                button(TouchAction.crouch),
                const SizedBox(width: gap),
                button(TouchAction.jump),
              ],
            ),
          ),
          Positioned(
            right: inset,
            top: inset,
            child: Semantics(
              label: 'Pausar partida',
              button: true,
              child: GestureDetector(
                onTap: onPause,
                child: _ControlFace(
                  size: math.min(48, size),
                  pixels: const ['XX.XX', 'XX.XX', 'XX.XX', 'XX.XX', 'XX.XX'],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _ControlFace extends StatelessWidget {
  const _ControlFace({
    required this.size,
    required this.pixels,
    this.held = false,
  });

  final double size;
  final List<String> pixels;
  final bool held;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: held ? const Color(0xdc8f4b28) : const Color(0x99331b14),
      border: Border.all(
        width: 2,
        color: held ? const Color(0xffffde91) : const Color(0xcce7ab66),
      ),
      boxShadow: const [
        BoxShadow(color: Color(0x99150b09), offset: Offset(2, 2)),
      ],
    ),
    child: CustomPaint(
      size: const Size.square(20),
      painter: _PixelIcon(pixels),
    ),
  );
}

class _PixelIcon extends CustomPainter {
  const _PixelIcon(this.pixels);

  final List<String> pixels;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xffffefd1)
      ..isAntiAlias = false;
    final scale = size.width / 5;
    for (var y = 0; y < pixels.length; y++) {
      for (var x = 0; x < pixels[y].length; x++) {
        if (pixels[y][x] == 'X') {
          canvas.drawRect(
            Rect.fromLTWH(x * scale, y * scale, scale, scale),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PixelIcon oldDelegate) => oldDelegate.pixels != pixels;
}
