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
                    "readValleyFragment" -> result.success(prefs.getBoolean("valleyFragment", false))
                    "saveValleyFragment" -> {
                        prefs.edit().putBoolean("valleyFragment", true).apply()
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
