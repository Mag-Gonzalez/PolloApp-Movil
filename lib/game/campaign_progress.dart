import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'campaign_storage_stub.dart'
    if (dart.library.js_interop) 'campaign_storage_browser.dart'
    as browser;

typedef ChapterStats = ({int score, int seconds});

class CampaignProgress {
  const CampaignProgress();

  static const _channel = MethodChannel('crav_chicken/endless_record');

  Future<ChapterStats?> chapterStats(int chapter) async {
    try {
      final raw = kIsWeb
          ? browser.readChapterStats(chapter)
          : await _channel.invokeMethod<String>('readChapterStats', chapter);
      final parts = raw?.split(',');
      if (parts == null || parts.length != 2) return null;
      final score = int.tryParse(parts[0]);
      final seconds = int.tryParse(parts[1]);
      if (score == null || seconds == null || score < 0 || seconds < 0) {
        return null;
      }
      return (score: score, seconds: seconds);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> completeChapter(int chapter, ChapterStats stats) async {
    if (chapter == 1) await completeValley();
    if (chapter == 2) await completeForest();
    if (await chapterStats(chapter) == null) {
      final raw = '${stats.score},${stats.seconds}';
      if (kIsWeb) {
        browser.writeChapterStats(chapter, raw);
      } else {
        try {
          await _channel.invokeMethod<void>('saveChapterStats', {
            'chapter': chapter,
            'stats': raw,
          });
        } on MissingPluginException {
          // Earlier native builds still support the original fragment flags.
        } on PlatformException {
          // The original fragment flags were already recorded.
        }
      }
    }
  }

  Future<void> reset() async {
    if (kIsWeb) {
      browser.resetFragments();
      return;
    }
    try {
      await _channel.invokeMethod<void>('resetCampaign');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }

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

  Future<bool> hasForestFragment() async {
    if (kIsWeb) return browser.readForestFragment();
    try {
      return await _channel.invokeMethod<bool>('readForestFragment') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> completeForest() async {
    if (kIsWeb) {
      browser.writeForestFragment();
      return;
    }
    try {
      await _channel.invokeMethod<void>('saveForestFragment');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
