package com.example.smart_alert_app

import android.content.Context
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray

class NotificationService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val extras = sbn.notification.extras
        val text = extras.getCharSequence("android.text")?.toString() ?: ""

        val prefs = getSharedPreferences("app", Context.MODE_PRIVATE)
        val entries = loadKeywordEntries(prefs)
        if (entries.isEmpty()) return

        val matchedSeconds = entries
            .filter { text.contains(it.first, ignoreCase = true) }
            .maxOfOrNull { it.second } ?: return

        val player = MediaPlayer.create(
            applicationContext,
            Settings.System.DEFAULT_RINGTONE_URI
        )

        player.start()

        Handler(Looper.getMainLooper()).postDelayed({
            if (player.isPlaying) {
                player.stop()
            }
            player.release()
        }, (matchedSeconds * 1000).toLong())
    }

    private fun loadKeywordEntries(prefs: android.content.SharedPreferences): List<Pair<String, Int>> {
        val jsonString = prefs.getString("match_words_json", null)
        if (!jsonString.isNullOrBlank()) {
            try {
                val array = JSONArray(jsonString)
                val items = mutableListOf<Pair<String, Int>>()
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val word = obj.optString("word", "").trim()
                    val seconds = obj.optInt("seconds", 3).coerceIn(1, 30)
                    if (word.isNotBlank()) {
                        items.add(word to seconds)
                    }
                }
                if (items.isNotEmpty()) return items
            } catch (_: Exception) {
            }
        }

        val fallbackSet = prefs.getStringSet("match_words", setOf("appel")) ?: setOf("appel")
        return fallbackSet.map { it.trim().ifEmpty { "appel" } to 3 }
    }
}
