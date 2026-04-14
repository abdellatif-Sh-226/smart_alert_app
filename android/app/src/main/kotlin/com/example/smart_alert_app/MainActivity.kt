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

                if (call.method == "setSeconds") {

                    val seconds = call.arguments as Int

                    val prefs = getSharedPreferences("app", MODE_PRIVATE)
                    prefs.edit()
                        .putInt("sound_seconds", seconds)
                        .apply()

                    result.success(null)
                }
            }
    }
}