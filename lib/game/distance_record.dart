import 'package:flutter/services.dart';

class DistanceRecord {
  const DistanceRecord();

  static const _channel = MethodChannel('crav_chicken/endless_record');

  Future<int> load() async {
    try {
      return await _channel.invokeMethod<int>('read') ?? 0;
    } on PlatformException {
      return 0;
    } on MissingPluginException {
      return 0;
    }
  }

  Future<void> save(int meters) async {
    try {
      await _channel.invokeMethod<void>('saveMax', meters);
    } on PlatformException {
      // The current run remains playable when local storage fails.
    } on MissingPluginException {
      // The Flutter test host has no mobile preference store.
    }
  }
}
