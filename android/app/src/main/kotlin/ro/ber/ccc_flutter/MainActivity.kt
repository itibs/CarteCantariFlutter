package ro.ber.ccc_flutter

import android.Manifest
import android.app.NotificationManager
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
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
                "ensureNotificationPermission" -> {
                    result.success(ensureNotificationPermission())
                }
                "dismissSongMediaNotification" -> {
                    dismissSongMediaNotification()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun ensureNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return true
        }
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                NOTIFICATION_PERMISSION_REQUEST,
            )
        }
        return granted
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
        private const val NOTIFICATION_PERMISSION_REQUEST = 1001
        private const val AUDIO_SERVICE_NOTIFICATION_ID = 1124
    }
}
