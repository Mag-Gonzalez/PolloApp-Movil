import 'dart:ui';

enum CharacterClip {
  idle(4, 0.260, loop: true),
  walk(4, 0.125, loop: true),
  run(4, 0.075, loop: true),
  jump(3, 0.085),
  fall(2, 0.080),
  land(3, 0.050),
  hurt(3, 0.150),
  death(4, 0.160),
  celebrate(4, 0.200, loop: true),
  patrol(4, 0.110, loop: true),
  pepperIdle(2, 0.320, loop: true),
  pepperDefeat(3, 0.140),
  picklePatrol(4, 0.110, loop: true),
  pickleIdle(2, 0.320, loop: true),
  pickleDefeat(3, 0.140),
  crouch(2, 0.140, loop: true);

  const CharacterClip(this.frames, this.frameTime, {this.loop = false});

  final int frames;
  final double frameTime;
  final bool loop;

  double get duration => frames * frameTime;
}

class CharacterAnimation {
  CharacterAnimation(this.clip);

  static const cellWidth = 48.0;
  static const cellHeight = 48.0;
  static const chickenBounds = Rect.fromLTWH(0, 0, cellWidth, cellHeight);
  static const pepperBounds = Rect.fromLTWH(14, 18, 20, 18);

  CharacterClip clip;
  double elapsed = 0;

  void reset(CharacterClip next) {
    clip = next;
    elapsed = 0;
  }

  void update(CharacterClip next, double dt) {
    if (next != clip) reset(next);
    elapsed += dt;
  }

  void draw(
    Canvas canvas,
    Image atlas,
    Paint paint,
    Rect bounds,
    Offset feet, {
    bool flip = false,
    bool reducedMotion = false,
  }) {
    final step = (elapsed / clip.frameTime).floor();
    final frame = reducedMotion && clip.loop
        ? 0
        : clip.loop
        ? step % clip.frames
        : step.clamp(0, clip.frames - 1);
    final source = bounds.shift(
      Offset(frame * cellWidth, clip.index * cellHeight),
    );
    final destination = Rect.fromLTWH(
      feet.dx.roundToDouble() - bounds.width / 2,
      feet.dy.roundToDouble() - bounds.height,
      bounds.width,
      bounds.height,
    );
    canvas.save();
    if (flip) {
      canvas.translate(destination.left + destination.right, 0);
      canvas.scale(-1, 1);
    }
    canvas.drawImageRect(atlas, source, destination, paint);
    canvas.restore();
  }
}
