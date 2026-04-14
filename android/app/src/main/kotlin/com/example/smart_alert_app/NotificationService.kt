package com.example.smart_alert_app

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.media.MediaPlayer

class NotificationService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val extras = sbn.notification.extras
        val text = extras.getCharSequence("android.text")?.toString() ?: ""

        if (text.contains("appel", true)) {
            val player = MediaPlayer.create(applicationContext, android.provider.Settings.System.DEFAULT_RINGTONE_URI)
            player.start()
        }
    }
}