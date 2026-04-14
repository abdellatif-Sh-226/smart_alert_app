package com.example.smart_alert_app

import android.content.Context
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray

private data class KeywordEntry(
    val word: String,
    val seconds: Int,
    val title: String,
)

class NotificationService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val extras = sbn.notification.extras
        val text = extras.getCharSequence("android.text")?.toString() ?: ""
        val notificationTitle = extras.getCharSequence("android.title")?.toString() ?: ""

        val prefs = getSharedPreferences("app", Context.MODE_PRIVATE)
        val entries = loadKeywordEntries(prefs)
        if (entries.isEmpty()) return

        val matchedSeconds = entries
            .filter { entry ->
                text.contains(entry.word, ignoreCase = true) &&
                    (entry.title.isBlank() || notificationTitle.contains(entry.title, ignoreCase = true))
            }
            .maxOfOrNull { it.seconds } ?: return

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

    private fun loadKeywordEntries(prefs: android.content.SharedPreferences): List<KeywordEntry> {
        val jsonString = prefs.getString("match_words_json", null)
        if (!jsonString.isNullOrBlank()) {
            try {
                val array = JSONArray(jsonString)
                val items = mutableListOf<KeywordEntry>()
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val word = obj.optString("word", "").trim()
                    val seconds = obj.optInt("seconds", 3).coerceIn(1, 30)
                    val title = obj.optString("title", "").trim()
                    if (word.isNotBlank()) {
                        items.add(KeywordEntry(word, seconds, title))
                    }
                }
                if (items.isNotEmpty()) return items
            } catch (_: Exception) {
            }
        }

        val fallbackSet = prefs.getStringSet("match_words", setOf("appel")) ?: setOf("appel")
        return fallbackSet.map { KeywordEntry(it.trim().ifEmpty { "appel" }, 3, "") }
    }
}
