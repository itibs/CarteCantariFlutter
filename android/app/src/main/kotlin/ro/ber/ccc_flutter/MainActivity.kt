package ro.ber.ccc_flutter

import android.app.NotificationManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            NOTIFICATIONS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "dismissSongMediaNotification" -> {
                    dismissSongMediaNotification()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun dismissSongMediaNotification() {
        try {
            // Idle alone leaves audio_service in the foreground while
            // androidStopForegroundOnPause is false, and Android ignores a cancel
            // of that foreground notification. Leave the foreground first.
            SongMediaForeground.leaveAndRemoveNotification()
            val manager = getSystemService(NotificationManager::class.java)
            manager?.cancel(AUDIO_SERVICE_NOTIFICATION_ID)
        } catch (_: Throwable) {
            // Closing the player must succeed even if the notification is already gone.
        }
    }

    companion object {
        private const val NOTIFICATIONS_CHANNEL =
            "ro.ber.ccc_flutter/notifications"
        private const val AUDIO_SERVICE_NOTIFICATION_ID = 1124
    }
}
