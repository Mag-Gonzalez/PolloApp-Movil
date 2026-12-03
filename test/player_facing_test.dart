import 'dart:typed_data';
import 'dart:ui';

import 'package:crav_chicken_mobile/game/character_animation.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Canvas orienta las poses del pollo y conserva la última dirección',
    () async {
      final game = CravGame();
      await game.onLoad();
      game.onGameResize(Vector2(CravGame.sceneWidth, CravGame.sceneHeight));
      game.reducedMotion = true;
      final atlas = await game.images.load('personajes.png');
      final source = (await atlas.toByteData())!;
      final upright = <CharacterClip>{
        CharacterClip.walk,
        CharacterClip.run,
        CharacterClip.jump,
        CharacterClip.fall,
        CharacterClip.idle,
      };

      for (final right in [true, false]) {
        game.restart();
        if (!right) {
          game.right = true;
          for (var i = 0; i < 43; i++) {
            game.update(1 / 60);
          }
        }
        game.left = !right;
        game.right = right;
        final seen = <CharacterClip>{};
        for (var i = 0; i < 30; i++) {
          game.update(1 / 60);
          if (seen.add(game.debugPlayerClip)) {
            await _expectFacing(game, atlas.width, source, right: right);
          }
        }
        game.left = game.right = false;
        game.jump();
        for (var i = 0; i < 80; i++) {
          game.update(1 / 60);
          if (upright.contains(game.debugPlayerClip) &&
              seen.add(game.debugPlayerClip)) {
            await _expectFacing(game, atlas.width, source, right: right);
          }
        }
        expect(seen, containsAll(upright));
      }

      game.restart();
      game.right = true;
      for (var i = 0; i < 150 && game.hud.value.lives == 3; i++) {
        game.update(1 / 60);
      }
      expect(game.debugPlayerClip, CharacterClip.hurt);
      await _expectFacing(game, atlas.width, source, right: true);
      game.right = false;
      game.left = true;
      game.update(1 / 60);
      game.left = false;
      game.update(1 / 60);
      expect(game.debugPlayerClip, CharacterClip.hurt);
      await _expectFacing(game, atlas.width, source, right: false);
    },
  );
}

Future<void> _expectFacing(
  CravGame game,
  int atlasWidth,
  ByteData source, {
  required bool right,
}) async {
  final clip = game.debugPlayerClip;
  final recorder = PictureRecorder();
  game.render(Canvas(recorder));
  final picture = recorder.endRecording();
  final width = CravGame.sceneWidth.toInt();
  final image = await picture.toImage(width, CravGame.sceneHeight.toInt());
  final pixels = (await image.toByteData())!;
  image.dispose();
  picture.dispose();

  const cell = 48;
  final player = game.debugPlayer;
  final cameraX = game.debugCamera.dx.round();
  final left = player.center.dx.round() - cameraX - cell ~/ 2;
  final top = player.bottom.round() - game.debugCamera.dy.round() - cell;
  var best = 0;
  for (var frame = 0; frame < clip.frames; frame++) {
    var matching = 0;
    var samples = 0;
    for (var y = 0; y < cell; y++) {
      for (var x = 0; x < cell; x++) {
        if (left + x < 0 ||
            left + x >= width ||
            top + y < 0 ||
            top + y >= CravGame.sceneHeight) {
          continue;
        }
        final rowOffset =
            ((clip.index * cell + y) * atlasWidth + frame * cell) * 4;
        final original = source.getUint32(rowOffset + 4 * x);
        final mirrored = source.getUint32(rowOffset + 4 * (cell - 1 - x));
        // Compare opaque asymmetric pixels, which disambiguate both facings.
        if (original == mirrored ||
            original & 0xff != 255 ||
            mirrored & 0xff != 255) {
          continue;
        }
        samples++;
        if (pixels.getUint32(4 * ((top + y) * width + left + x)) ==
            (right ? mirrored : original)) {
          matching++;
        }
      }
    }
    if (samples > 0 && matching == samples) best = samples;
  }
  expect(
    best,
    greaterThan(20),
    reason: '${clip.name} hacia ${right ? 'derecha' : 'izquierda'}',
  );
}
