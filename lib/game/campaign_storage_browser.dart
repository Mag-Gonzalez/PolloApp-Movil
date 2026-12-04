import 'dart:js_interop';

@JS('localStorage')
external _Storage get _storage;

extension type _Storage(JSObject _) implements JSObject {
  external JSString? getItem(JSString key);
  external void setItem(JSString key, JSString value);
  external void removeItem(JSString key);
}

const _valleyKey = 'pollo-en-fuga.fragmento-valle.v1';
String _statsKey(int chapter) => 'pollo-en-fuga.chapter-$chapter.stats.v1';

String? readChapterStats(int chapter) {
  try {
    return _storage.getItem(_statsKey(chapter).toJS)?.toDart;
  } catch (_) {
    return null;
  }
}

void writeChapterStats(int chapter, String stats) {
  try {
    _storage.setItem(_statsKey(chapter).toJS, stats.toJS);
  } catch (_) {
    return;
  }
}

const _forestKey = 'pollo-en-fuga.fragmento-jardin.v1';

bool _read(String key) {
  try {
    return _storage.getItem(key.toJS)?.toDart == '1';
  } catch (_) {
    return false;
  }
}

void _write(String key) {
  try {
    _storage.setItem(key.toJS, '1'.toJS);
  } catch (_) {
    return;
  }
}

void resetFragments() {
  try {
    _storage.removeItem(_valleyKey.toJS);
    _storage.removeItem(_forestKey.toJS);
    for (var chapter = 1; chapter <= 3; chapter++) {
      _storage.removeItem(_statsKey(chapter).toJS);
    }
  } catch (_) {
    return;
  }
}

bool readFragment() => _read(_valleyKey);

void writeFragment() => _write(_valleyKey);

bool readForestFragment() => _read(_forestKey);

void writeForestFragment() => _write(_forestKey);

const _audioSettingsKey = 'pollo-en-fuga.audio.v1';

String? readAudioSettings() => _storage.getItem(_audioSettingsKey.toJS)?.toDart;

void writeAudioSettings(String settings) =>
    _storage.setItem(_audioSettingsKey.toJS, settings.toJS);
