package com.example.smart_alert_app

import android.content.Context
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class NotificationService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val extras = sbn.notification.extras
        val text = extras.getCharSequence("android.text")?.toString() ?: ""

        val prefs = getSharedPreferences("app", Context.MODE_PRIVATE)
        val seconds = prefs.getInt("sound_seconds", 3)
        val keywordSet = prefs.getStringSet("match_words", setOf("appel")) ?: setOf("appel")

        val keywords = keywordSet.map { it.trim() }.filter { it.isNotEmpty() }
        if (keywords.isEmpty()) return
        if (!keywords.any { text.contains(it, ignoreCase = true) }) return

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
        }, (seconds * 1000).toLong())
    }
}
