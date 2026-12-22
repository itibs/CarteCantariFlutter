package ro.ber.ccc_flutter

import android.app.NotificationManager
import android.app.Service
import android.os.PowerManager
import androidx.core.app.ServiceCompat

/**
 * Takes audio_service out of the foreground and removes its media notification.
 *
 * audio_service 0.18.19 leaves the service in the foreground on idle when
 * androidStopForegroundOnPause is false. Android then ignores a plain
 * notification cancel, so hide has to stop the foreground service itself.
 */
internal object SongMediaForeground {
    private const val AUDIO_SERVICE_CLASS =
        "com.ryanheise.audioservice.AudioService"
    private const val NOTIFICATION_ID = 1124

    fun leaveAndRemoveNotification() {
        try {
            val service = audioServiceInstance() ?: return
            invokeStop(service)
            ServiceCompat.stopForeground(
                service,
                ServiceCompat.STOP_FOREGROUND_REMOVE,
            )
            setNotificationCreated(service, false)
            releaseWakeLock(service)
            service.getSystemService(NotificationManager::class.java)
                ?.cancel(NOTIFICATION_ID)
        } catch (_: Throwable) {
            // Hiding the player must never crash the app if the service is
            // already gone or audio_service internals have changed.
        }
    }

    private fun audioServiceInstance(): Service? {
        return try {
            val clazz = Class.forName(AUDIO_SERVICE_CLASS)
            val field = clazz.getDeclaredField("instance")
            field.isAccessible = true
            field.get(null) as? Service
        } catch (_: Throwable) {
            null
        }
    }

    private fun invokeStop(service: Service) {
        try {
            service.javaClass.getMethod("stop").invoke(service)
        } catch (_: Throwable) {
            // The session can still leave the foreground if stop() is unavailable.
        }
    }

    private fun setNotificationCreated(service: Service, created: Boolean) {
        try {
            val field = service.javaClass.getDeclaredField("notificationCreated")
            field.isAccessible = true
            field.setBoolean(service, created)
        } catch (_: Throwable) {
            // A later metadata update might restore the notification if this fails.
        }
    }

    private fun releaseWakeLock(service: Service) {
        try {
            val field = service.javaClass.getDeclaredField("wakeLock")
            field.isAccessible = true
            val wakeLock = field.get(service) as? PowerManager.WakeLock
            if (wakeLock?.isHeld == true) {
                wakeLock.release()
            }
        } catch (_: Throwable) {
            // Playback can still stop if the wake lock cannot be released here.
        }
    }
}
