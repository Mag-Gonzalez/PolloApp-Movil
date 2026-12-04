package es.cravchicken.crav_chicken_mobile

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val prefs = getSharedPreferences("endless", MODE_PRIVATE)
        MethodChannel(engine.dartExecutor.binaryMessenger, "crav_chicken/endless_record")
            .setMethodCallHandler { call, result ->
                val previous = prefs.getInt("distance", 0)
                when (call.method) {
                    "read" -> result.success(previous)
                    "readAudioSettings" -> result.success(prefs.getString("audioSettings", null))
                    "writeAudioSettings" -> {
                        prefs.edit().putString("audioSettings", call.arguments as? String).apply()
                        result.success(null)
                    }
                    "readValleyFragment" -> result.success(prefs.getBoolean("valleyFragment", false))
                    "saveValleyFragment" -> {
                        prefs.edit().putBoolean("valleyFragment", true).apply()
                        result.success(null)
                    }
                    "readForestFragment" -> result.success(prefs.getBoolean("forestFragment", false))
                    "saveForestFragment" -> {
                        prefs.edit().putBoolean("forestFragment", true).apply()
                        result.success(null)
                    }
                    "readChapterStats" -> {
                        val chapter = call.arguments as? Int
                        result.success(prefs.getString("chapterStats.$chapter", null))
                    }
                    "saveChapterStats" -> {
                        val chapter = call.argument<Int>("chapter")
                        val stats = call.argument<String>("stats")
                        if (chapter != null && stats != null &&
                            !prefs.contains("chapterStats.$chapter")) {
                            prefs.edit().putString("chapterStats.$chapter", stats).apply()
                        }
                        result.success(null)
                    }
                    "resetCampaign" -> {
                        val edit = prefs.edit().remove("valleyFragment").remove("forestFragment")
                        for (chapter in 1..3) edit.remove("chapterStats.$chapter")
                        edit.apply()
                        result.success(null)
                    }
                    "saveMax" -> {
                        val distance = call.arguments as? Int
                        if (distance == null) {
                            result.error("distance", "Expected an integer distance", null)
                        } else {
                            if (distance > previous) {
                                prefs.edit().putInt("distance", distance).apply()
                            }
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
