import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'campaign_storage_stub.dart'
    if (dart.library.js_interop) 'campaign_storage_browser.dart'
    as storage;
import 'game_audio_cues.dart';

typedef AudioSettings = ({double music, double effects, bool muted});

class GameAudio with WidgetsBindingObserver {
  GameAudio() {
    WidgetsBinding.instance.addObserver(this);
  }

  static const defaults = (music: .6, effects: .8, muted: false);
  static const _channel = MethodChannel('crav_chicken/endless_record');
  static const _directory = 'game/audio';
  final settings = ValueNotifier<AudioSettings>(defaults);
  final _cache = AudioCache();
  final _webAssets = <String, Future<Source>>{};
  Future<void> _preload = Future.value();
  final _clock = Stopwatch()..start();
  final _lastPlayed = <GameSound, int>{};
  final _voices = <_EffectVoice>[];
  AudioPlayer? _music;
  GameTrack? _requested;
  GameTrack? _loaded;
  GameTrack? _afterFanfare;
  StreamSubscription<void>? _musicCompletion;
  bool _paused = false;
  bool _background = false;
  bool _closed = false;
  bool _ready = false;
  Future<void> _musicQueue = Future.value();
  Future<void> _saveQueue = Future.value();

  Future<void> open() async {
    await _quiet(() async {
      final raw = kIsWeb
          ? storage.readAudioSettings()
          : await _channel.invokeMethod<String>('readAudioSettings');
      if (_closed || raw == null) return;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      double volume(String key, double fallback) =>
          (json[key] is num ? (json[key] as num).toDouble() : fallback).clamp(
            0.0,
            1.0,
          );
      settings.value = (
        music: volume('music', defaults.music),
        effects: volume('effects', defaults.effects),
        muted: json['muted'] == true,
      );
    });
    if (_closed) return;
    _ready = true;
    retryPlayback();
    _preload = _quiet(() async {
      final effects = GameSound.values.map(_effectPath);
      if (kIsWeb) {
        await Future.wait([
          for (final effect in effects) _source(effect),
          for (final track in GameTrack.values) _source(_trackPath(track)),
        ]);
      } else {
        await _cache.loadAll(effects.toList());
      }
    });
  }

  void changeSettings(AudioSettings next) {
    if (_closed) return;
    settings.value = next;
    if (next.muted || next.effects == 0) _stopEffects();
    retryPlayback();
    final raw = jsonEncode({
      'music': next.music,
      'effects': next.effects,
      'muted': next.muted,
    });
    _saveQueue = _saveQueue.then(
      (_) => _quiet(() async {
        if (kIsWeb) {
          storage.writeAudioSettings(raw);
        } else {
          await _channel.invokeMethod<void>('writeAudioSettings', raw);
        }
      }),
    );
  }

  void scene(GameTrack? track) {
    if (_requested == track || _closed) return;
    _requested = track;
    retryPlayback();
  }

  void bossClear(GameTrack resume) {
    _afterFanfare = resume;
    scene(GameTrack.bossClear);
  }

  void suspend(bool paused) {
    if (_paused == paused || _closed) return;
    _paused = paused;
    if (paused) _stopEffects();
    retryPlayback();
  }

  void endScene() {
    _stopEffects();
    scene(null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _background = state != AppLifecycleState.resumed;
    if (_background) _stopEffects();
    retryPlayback();
  }

  void retryPlayback() {
    if (!_ready || _closed) return;
    _musicQueue = _musicQueue.then((_) => _quiet(_syncMusic));
  }

  Future<void> _syncMusic() async {
    if (_closed) return;
    final track = _requested;
    if (_loaded != track) {
      await _music?.stop();
      _loaded = null;
    }
    if (_closed || track != _requested) return;
    final volume = track == GameTrack.bossClear
        ? settings.value.effects
        : settings.value.music;
    if (track == GameTrack.bossClear && (settings.value.muted || volume == 0)) {
      scene(_afterFanfare);
      return;
    }
    if (track == null ||
        _paused ||
        _background ||
        settings.value.muted ||
        volume == 0) {
      if (_music?.state == PlayerState.playing) await _music!.pause();
      return;
    }
    final player = _music ??= _createMusicPlayer();
    if (player.volume != volume) await player.setVolume(volume);
    if (_loaded == track) {
      if (player.state == PlayerState.paused) await player.resume();
      return;
    }
    await player.setReleaseMode(
      track.loop ? ReleaseMode.loop : ReleaseMode.stop,
    );
    final source = await _source(_trackPath(track));
    if (_closed ||
        track != _requested ||
        _paused ||
        _background ||
        settings.value.muted) {
      return;
    }
    await player.play(source);
    _loaded = track;
  }

  AudioPlayer _createMusicPlayer() {
    final player = AudioPlayer()
      ..audioCache = _cache
      ..positionUpdater = null;
    _musicCompletion = player.onPlayerComplete.listen((_) {
      if (_loaded == GameTrack.bossClear && _requested == _loaded) {
        scene(_afterFanfare);
      }
    });
    return player;
  }

  static String _trackPath(GameTrack track) {
    final group = track == GameTrack.bossClear ? 'sfx' : 'music';
    return '$_directory/$group/${track.file}.mp3';
  }

  Future<Source> _source(String path) async {
    if (!kIsWeb) return AssetSource(path);
    // Keep packaged audio available for the rest of the session when offline.
    return _webAssets.putIfAbsent(path, () async {
      try {
        final data = await rootBundle.load('assets/$path');
        return BytesSource(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          mimeType: 'audio/mpeg',
        );
      } catch (_) {
        _webAssets.remove(path);
        rethrow;
      }
    });
  }

  static String _effectPath(GameSound sound) =>
      '$_directory/sfx/${sound.file}.mp3';

  void effect(GameSound sound, {bool interface = false}) {
    final mix = settings.value;
    if (!_ready ||
        _closed ||
        _background ||
        _paused && !interface ||
        mix.muted ||
        mix.effects == 0) {
      return;
    }
    final now = _clock.elapsedMilliseconds;
    if (now - (_lastPlayed[sound] ?? -1000) < sound.cooldownMs) return;
    var voice = _voices.where((voice) => !voice.busy).firstOrNull;
    if (voice == null) {
      if (_voices.length >= 4) return;
      voice = _EffectVoice(_cache);
      _voices.add(voice);
    }
    _lastPlayed[sound] = now;
    voice.play(() => _source(_effectPath(sound)), mix.effects * sound.gain);
  }

  void _stopEffects() {
    for (final voice in _voices) {
      voice.stop();
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    WidgetsBinding.instance.removeObserver(this);
    settings.dispose();
    unawaited(
      _quiet(() async {
        await Future.wait([
          for (final voice in _voices) voice.close(),
          _musicQueue.then((_) async {
            await _musicCompletion?.cancel();
            await _music?.dispose();
          }),
          _preload,
        ]);
        _webAssets.clear();
        await _cache.clearAll();
      }),
    );
  }
}

Future<void> _quiet(Future<void> Function() action) async {
  try {
    await action();
  } on MissingPluginException {
    // Audio is optional on platforms without a registered backend.
  } catch (error) {
    debugPrint('Pollo en fuga | audio: $error');
  }
}

class _EffectVoice {
  _EffectVoice(AudioCache cache)
    : player = AudioPlayer()
        ..audioCache = cache
        ..positionUpdater = null {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _queue = _quiet(
        () => player.setAudioContext(
          AudioContext(
            android: const AudioContextAndroid(
              usageType: AndroidUsageType.game,
              contentType: AndroidContentType.sonification,
              audioFocus: AndroidAudioFocus.none,
            ),
          ),
        ),
      );
    }
    _completion = player.onPlayerComplete.listen((_) => busy = false);
  }

  final AudioPlayer player;
  late final StreamSubscription<void> _completion;
  Future<void> _queue = Future.value();
  bool busy = false;
  int _generation = 0;

  void play(Future<Source> Function() load, double volume) {
    busy = true;
    final generation = ++_generation;
    _queue = _queue.then(
      (_) => _quiet(() async {
        if (generation != _generation) return;
        try {
          final source = await load();
          if (generation == _generation) {
            await player.play(source, volume: volume);
          }
        } catch (_) {
          if (generation == _generation) busy = false;
          rethrow;
        }
      }),
    );
  }

  void stop() {
    _generation++;
    busy = false;
    _queue = _queue.then((_) => _quiet(player.stop));
  }

  Future<void> close() async {
    stop();
    await _completion.cancel();
    await _queue;
    await _quiet(player.dispose);
  }
}

class GameAudioScope extends InheritedWidget {
  const GameAudioScope({super.key, required this.audio, required super.child});

  final GameAudio? audio;

  static GameAudio? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameAudioScope>()?.audio;

  @override
  bool updateShouldNotify(GameAudioScope oldWidget) => audio != oldWidget.audio;
}
