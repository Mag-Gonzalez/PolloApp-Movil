import 'dart:ui';

const ink = Color(0xff3b1f12);

void pixelRect(
  Canvas canvas,
  double x,
  double y,
  double w,
  double h,
  Color color,
) {
  if (w <= 0 || h <= 0) return;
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
  if (rows.isEmpty) return;
  final width = rows.first.length;
  final paint = Paint()..isAntiAlias = false;
  for (var row = 0; row < rows.length; row++) {
    final currentRow = rows[row];
    for (var col = 0; col < width && col < currentRow.length; col++) {
      final color = palette[currentRow[col]];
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

/// Chile enemigo, 10x9 px (se dibuja a escala 2).
const pepper = [
  '.......GG.',
  '......GG..',
  '.....GG...',
  '..###G....',
  '.#RRR#....',
  '#RRHRR#...',
  '#RRRRRR#..',
  '.#RRRRR#..',
  '..######..',
];

const pepperPalette = {
  '#': ink,
  'R': Color(0xffd63031),
  'H': Color(0xffff7852),
  'G': Color(0xff2e7d32),
};

/// Salsa que sale de los bloques, 6x9 px (se dibuja a escala 2).
const sauce = [
  '..##..',
  '..#L#.',
  '.#LLL#',
  '#LLLL#',
  '#LWL#.',
  '#LWL#.',
  '#LLLL#',
  '#LLLL#',
  '.####.',
];

const saucePalette = {'#': ink, 'L': Color(0xffd33b30), 'W': Color(0xfffff6e6)};

/// Botella de ketchup, 8x21 px.
const ketchupBottle = [
  '...##...',
  '...SC...',
  '...SC...',
  '..#HH#..',
  '..#LL#..',
  '.#HLLS#.',
  '.#HLLS#.',
  '#HLLLLS#',
  '#HLWWLS#',
  '#HWCCWS#',
  '#HWCCWS#',
  '#HLWWLS#',
  '#HLLLLS#',
  '#HLLLLS#',
  '#HLLLLS#',
  '#HLLLLS#',
  '#HLLLLS#',
  '#LLLSSS#',
  '#LSSSSS#',
  '.#SSSS#.',
  '..####..',
];

const ketchupPalette = {
  '#': ink,
  'L': Color(0xffbe452e),
  'H': Color(0xffe57948),
  'S': Color(0xff893325),
  'W': Color(0xffe8c997),
  'C': Color(0xffa34e31),
};

const mustardBottle = ketchupBottle;

const mustardPalette = {
  '#': ink,
  'L': Color(0xffc28e3b),
  'H': Color(0xffedb758),
  'S': Color(0xff936131),
  'W': Color(0xffe8c997),
  'C': Color(0xff9e6332),
};

/// Tarro de encurtidos, 10x11 px.
const jar = [
  '...##.....',
  '..#LL#....',
  '..####....',
  '.#LLLL#...',
  '#LLLLLL#..',
  '#LYYYYL#..',
  '#LYYYYL#..',
  '#LYYYYL#..',
  '#LYYYYL#..',
  '#LLLLLL#..',
  '.######...',
];

const jarPalette = {'#': ink, 'L': Color(0xffcdb496), 'Y': Color(0xfff2b23c)};

/// Rodaja de limón, 14x10 px.
const lemon = [
  '....####......',
  '..##YYYY##....',
  '.#YYWWWWYY#...',
  '#YYWWYYWWYY#..',
  '#YWWYYYYWWY#..',
  '#YWWYYYYWWY#..',
  '#YYWWYYWWYY#..',
  '.#YYWWWWYY#...',
  '..##YYYY##....',
  '....####......',
];

const lemonPalette = {'#': ink, 'Y': Color(0xfff4d03f), 'W': Color(0xfffff6d5)};

/// Bloque sólido de galleta tostada.
void drawBrickBlock(Canvas canvas, Rect block) {
  final x = block.left;
  final y = block.top;
  pixelRect(canvas, x, y, block.width, block.height, ink);
  pixelRect(canvas, x + 1, y + 1, 16, 16, const Color(0xffb57342));
  pixelRect(canvas, x + 1, y + 1, 16, 2, const Color(0xffdb9d61));
  pixelRect(canvas, x + 2, y + 15, 14, 2, const Color(0xff864a2e));
  for (final (dx, dy) in [
    (4.0, 5.0),
    (11.0, 5.0),
    (7.0, 9.0),
    (13.0, 11.0),
    (4.0, 13.0),
  ]) {
    pixelRect(canvas, x + dx, y + dy, 2, 1, const Color(0xff8c512f));
    pixelRect(canvas, x + dx + 1, y + dy + 1, 1, 1, const Color(0xffd29558));
  }
}
