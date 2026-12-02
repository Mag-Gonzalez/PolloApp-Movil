import 'dart:ui';

const ink = Color(0xff47272a);

void pixelRect(
  Canvas canvas,
  double x,
  double y,
  double w,
  double h,
  Color color,
) {
  canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
}

void pixelSprite(
  Canvas canvas,
  List<String> rows,
  Map<String, Color> palette,
  double x,
  double y, {
  bool flip = false,
  int scale = 2,
}) {
  final width = rows.first.length;
  final paint = Paint()..isAntiAlias = false;
  for (var row = 0; row < rows.length; row++) {
    for (var col = 0; col < width; col++) {
      final color = palette[rows[row][col]];
      if (color == null) continue;
      paint.color = color;
      final column = flip ? width - 1 - col : col;
      canvas.drawRect(
        Rect.fromLTWH(
          x + column * scale,
          y + row * scale,
          scale.toDouble(),
          scale.toDouble(),
        ),
        paint,
      );
    }
  }
}

const chicken = [
  '.......##...',
  '......#GG#..',
  '.....#GYG#..',
  '....#GYYGG#.',
  '...#GYGYGG#.',
  '..##WW#WW##.',
  '..#GW#GW#G#.',
  '.#GGWGGWWG#.',
  '.#YGGGGGGG#.',
  '.#GGY###GG#.',
  '.#GYYGGYGG#.',
  '..#GYGYYGG#.',
  '..#GGGYGG##.',
  '...#GGGG##..',
  '....####....',
];

const chickenPalette = {
  '#': ink,
  'G': Color(0xffd78032),
  'Y': Color(0xfff6b747),
  'W': Color(0xfffff4d8),
};

const pepper = [
  '.......SS.',
  '......SLS.',
  '.....RRSS.',
  '....RHRR#.',
  '....RHRR#.',
  '...RHRR#..',
  '.RRHRR#...',
  '#RRRR#....',
  '.####.....',
];

const pepperPalette = {
  '#': ink,
  'R': Color(0xffd33b30),
  'H': Color(0xffff7852),
  'S': Color(0xff37523d),
  'L': Color(0xff719052),
};

const sauce = [
  '..##..',
  '..#H..',
  '.####.',
  '#HRRR#',
  '#HHHR#',
  '#HYYR#',
  '#HRRR#',
  '#HRRR#',
  '.####.',
];

const saucePalette = {
  '#': ink,
  'H': Color(0xffff7852),
  'R': Color(0xffbf342d),
  'Y': Color(0xffffca73),
};

void drawBlock(Canvas canvas, Rect block, {required bool used}) {
  final x = block.left;
  final y = block.top;
  pixelRect(canvas, x, y, 18, 18, ink);
  pixelRect(
    canvas,
    x + 1,
    y + 1,
    16,
    16,
    used ? const Color(0xffaa6042) : const Color(0xffd88036),
  );
  pixelRect(
    canvas,
    x + 2,
    y + 2,
    14,
    13,
    used ? const Color(0xffba7550) : const Color(0xfffac457),
  );
  for (final dx in [2.0, 14.0]) {
    for (final dy in [2.0, 14.0]) {
      pixelRect(canvas, x + dx, y + dy, 2, 2, const Color(0xffa75831));
    }
  }
  if (used) return;
  pixelSprite(
    canvas,
    const ['.###.', '#...#', '...#.', '..#..', '.....', '..#..'],
    const {'#': Color(0xff86452d)},
    x + 4,
    y + 3,
    scale: 2,
  );
}
