import 'dart:js_interop';

@JS('localStorage')
external _Storage get _storage;

extension type _Storage(JSObject _) implements JSObject {
  external JSString? getItem(JSString key);
  external void setItem(JSString key, JSString value);
}

const _key = 'pollo-en-fuga.fragmento-valle.v1';

bool readFragment() {
  try {
    return _storage.getItem(_key.toJS)?.toDart == '1';
  } catch (_) {
    return false;
  }
}

void writeFragment() {
  try {
    _storage.setItem(_key.toJS, '1'.toJS);
  } catch (_) {
    return;
  }
}
