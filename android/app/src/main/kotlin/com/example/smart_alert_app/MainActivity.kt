package com.example.smart_alert_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {

    private val CHANNEL = "smart_alert"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                val prefs = getSharedPreferences("app", MODE_PRIVATE)

                when (call.method) {
                    "setSeconds" -> {
                        val seconds = call.arguments as Int
                        prefs.edit().putInt("sound_seconds", seconds).apply()
                        result.success(null)
                    }
                    "setKeyword" -> {
                        val keyword = call.arguments as String? ?: "appel"
                        prefs.edit().putString("match_word", keyword).apply()
                        result.success(null)
                    }
                    "getSettings" -> {
                        val settings = mapOf(
                            "sound_seconds" to prefs.getInt("sound_seconds", 3),
                            "match_word" to prefs.getString("match_word", "appel")
                        )
                        result.success(settings)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}