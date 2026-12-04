import 'dart:js_interop';

@JS('window.matchMedia')
external _MediaQueryList _matchMedia(JSString query);

extension type _MediaQueryList(JSObject _) implements JSObject {
  external bool get matches;
}

bool get isCoarseBrowserPointer =>
    _matchMedia('(pointer: coarse)'.toJS).matches;
