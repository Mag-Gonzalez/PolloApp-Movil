import 'dart:async';
import 'dart:convert';

import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/game_audio.dart';
import 'package:crav_chicken_mobile/game/game_audio_cues.dart';
import 'package:crav_chicken_mobile/game/game_chapter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cada pista y efecto se incluye en el paquete local', () async {
    final assets = {
      for (final track in GameTrack.values)
        'assets/game/audio/${track == GameTrack.bossClear ? 'sfx' : 'music'}/${track.file}.mp3',
      for (final sound in GameSound.values)
        'assets/game/audio/sfx/${sound.file}.mp3',
    };
    expect(assets, hasLength(30));
    for (final asset in assets) {
      final data = await rootBundle.load(asset);
      expect(data.lengthInBytes, greaterThan(500), reason: asset);
    }
  });

  test('restaura volúmenes independientes y silencio al reabrir', () async {
    const channel = MethodChannel('crav_chicken/endless_record');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final written = Completer<void>();
    String? stored;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'writeAudioSettings') {
        stored = call.arguments as String;
        written.complete();
      }
      return stored;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final audio = GameAudio();
    expect(audio.settings.value, (music: .6, effects: .8, muted: false));
    audio.changeSettings((music: .31, effects: .72, muted: true));
    await written.future;
    expect(jsonDecode(stored!), {'music': .31, 'effects': .72, 'muted': true});
    audio.close();

    final reopened = GameAudio();
    await reopened.open();
    expect(reopened.settings.value, (music: .31, effects: .72, muted: true));
    reopened.close();
  });

  for (final chapter in [
    GameChapter.valley,
    GameChapter.forest,
    GameChapter.kitchen,
  ]) {
    test('${chapter.hudLabel}: señales de escena y combate', () async {
      final tracks = <GameTrack>[];
      final sounds = <GameSound>[];
      final game = CravGame(
        chapter: chapter,
        saveProgress: false,
        onTrack: tracks.add,
        onSound: sounds.add,
      );
      await game.onLoad();
      void advance(int frames) {
        for (var i = 0; i < frames; i++) {
          game.update(1 / 120);
        }
      }

      game.restart();
      game.jump();
      advance(140);
      game.setCrouch(true);
      advance(1);
      expect(
        sounds,
        containsAllInOrder([GameSound.jump, GameSound.land, GameSound.crouch]),
      );

      game.debugStartAtSegment(chapter.bossIndex);
      final boss = game.debugArena!;
      game.debugPlacePlayer(Offset(boss.start + 57, 183));
      advance(1);
      expect(tracks.last, GameTrack.boss(chapter.fragmentNumber));

      void stomp() {
        boss.phase = BossPhase.exposed;
        boss.elapsed = 0;
        game.debugPlacePlayer(
          Offset(boss.body.center.dx, boss.body.top - 4),
          grounded: false,
        );
        advance(14);
      }

      stomp();
      expect(sounds.where((sound) => sound == GameSound.bossHit), hasLength(1));
      boss.health = 1;
      stomp();
      expect(boss.cleared, isTrue);
      expect(
        sounds,
        containsAllInOrder([
          GameSound.bossHit,
          GameSound.bossDefeat,
          GameSound.fragment,
          GameSound.door,
        ]),
      );
      game.debugPlacePlayer(Offset(game.finishX + 14, 183));
      advance(1);
      expect(game.chapterComplete, isTrue);
      expect(sounds.last, GameSound.complete);

      game.debugStartAtSegment(chapter.bossIndex);
      final retryBoss = game.debugArena!..phase = BossPhase.exposed;
      game.hud.value = (score: 0, sauces: 0, lives: 1);
      game.debugPlacePlayer(Offset(retryBoss.body.center.dx, 183));
      advance(1);
      expect(game.hud.value.lives, 0);
      expect(sounds.last, GameSound.damage);
      expect(tracks.last, GameTrack.gameOver);
    });
  }
}
