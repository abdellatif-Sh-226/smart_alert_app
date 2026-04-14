import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper

class NotificationService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) {

        val extras = sbn.notification.extras
        val text = extras.getCharSequence("android.text")?.toString() ?: ""

        if (text.contains("appel", true)) {

            val prefs = applicationContext.getSharedPreferences("FlutterSharedPreferences", 0)
            val duration = prefs.getInt("sound_duration", 5000)

            val player = MediaPlayer.create(
                applicationContext,
                android.provider.Settings.System.DEFAULT_RINGTONE_URI
            )

            player.start()

            Handler(Looper.getMainLooper()).postDelayed({
                player.stop()
                player.release()
            }, duration.toLong())
        }
    }
}