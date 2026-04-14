package com.example.smart_alert_app

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity: FlutterActivity() {

    private val CHANNEL = "smart_alert"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                val prefs = getSharedPreferences("app", Context.MODE_PRIVATE)

                when (call.method) {
                    "setSeconds" -> {
                        val seconds = call.arguments as Int
                        prefs.edit().putInt("sound_seconds", seconds).apply()
                        result.success(null)
                    }
                    "setKeyword" -> {
                        val keyword = call.arguments as String? ?: "appel"
                        val jsonArray = JSONArray().apply {
                            put(JSONObject().apply {
                                put("word", keyword.trim())
                                put("seconds", 3)
                                put("title", "")
                            })
                        }
                        prefs.edit().putString("match_words_json", jsonArray.toString()).apply()
                        result.success(null)
                    }
                    "setKeywords" -> {
                        val rawList = call.arguments as? List<*>
                        val jsonArray = JSONArray()
                        rawList?.forEach { item ->
                            if (item is Map<*, *>) {
                                val word = item["word"] as? String
                                val seconds = when (val argSeconds = item["seconds"]) {
                                    is Int -> argSeconds
                                    is Double -> argSeconds.toInt()
                                    is Long -> argSeconds.toInt()
                                    is String -> argSeconds.toIntOrNull() ?: 3
                                    else -> 3
                                }
                                val title = item["title"] as? String ?: ""
                                if (!word.isNullOrBlank()) {
                                    jsonArray.put(JSONObject().apply {
                                        put("word", word.trim())
                                        put("seconds", seconds.coerceIn(1, 30))
                                        put("title", title.trim())
                                    })
                                }
                            }
                        }
                        if (jsonArray.length() == 0) {
                            jsonArray.put(JSONObject().apply {
                                put("word", "appel")
                                put("seconds", 3)
                                put("title", "")
                            })
                        }
                        prefs.edit().putString("match_words_json", jsonArray.toString()).apply()
                        result.success(null)
                    }
                    "getSettings" -> {
                        val settings = mapOf(
                            "sound_seconds" to prefs.getInt("sound_seconds", 3),
                            "match_words" to loadKeywordSettings(prefs)
                        )
                        result.success(settings)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun loadKeywordSettings(prefs: android.content.SharedPreferences): List<Map<String, Any>> {
        val jsonString = prefs.getString("match_words_json", null)
        if (!jsonString.isNullOrBlank()) {
            try {
                val array = JSONArray(jsonString)
                val items = mutableListOf<Map<String, Any>>()
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val word = obj.optString("word", "").trim()
                    val seconds = obj.optInt("seconds", 3).coerceIn(1, 30)
                    val title = obj.optString("title", "").trim()
                    if (word.isNotBlank()) {
                        items.add(
                            mapOf(
                                "word" to word,
                                "seconds" to seconds,
                                "title" to title,
                            ),
                        )
                    }
                }
                if (items.isNotEmpty()) {
                    return items
                }
            } catch (_: Exception) {
            }
        }
        val fallbackSet = prefs.getStringSet("match_words", setOf("appel")) ?: setOf("appel")
        return fallbackSet.map {
            mapOf(
                "word" to it.trim().ifEmpty { "appel" },
                "seconds" to 3,
                "title" to "",
            )
        }
    }
}