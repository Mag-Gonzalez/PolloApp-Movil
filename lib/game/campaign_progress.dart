import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'campaign_storage_stub.dart'
    if (dart.library.js_interop) 'campaign_storage_browser.dart'
    as browser;

class CampaignProgress {
  const CampaignProgress();

  static const _channel = MethodChannel('crav_chicken/endless_record');

  Future<bool> hasValleyFragment() async {
    if (kIsWeb) return browser.readFragment();
    try {
      return await _channel.invokeMethod<bool>('readValleyFragment') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> completeValley() async {
    if (kIsWeb) {
      browser.writeFragment();
      return;
    }
    try {
      await _channel.invokeMethod<void>('saveValleyFragment');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
