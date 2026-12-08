package com.candarnetwork.carbox

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * Telefon kilitliyken de GPS ölçümünün sürmesi için ön plan servisi (konum türü).
 * "Park hâlindeyim" onayı verilince telefondan başlatılır; onay geri alınınca kendini durdurur.
 */
class ParkingLocationService : Service() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel(this)
        try {
            ServiceCompat.startForeground(
                this, NOTIFICATION_ID, buildNotification(),
                ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION,
            )
        } catch (_: Exception) {
            // Ön plan servisi başlatılamazsa (ör. izin yok) ölçüm yalnızca uygulama açıkken sürer.
            stopSelf()
            return
        }
        ParkingGate.acquire(this, HOLDER)
        scope.launch {
            ParkingGate.state.collect { state ->
                if (!state.userConfirmedParked) stopSelf()
            }
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = START_NOT_STICKY

    override fun onDestroy() {
        scope.cancel()
        ParkingGate.release(HOLDER)
        super.onDestroy()
    }

    private fun buildNotification(): Notification {
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_car)
            .setContentTitle(getString(R.string.notif_title))
            .setContentText(getString(R.string.notif_text))
            .setContentIntent(open)
            .setOngoing(true)
            .setSilent(true)
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "parking_gate"
        private const val NOTIFICATION_ID = 42
        private const val HOLDER = "service"

        fun start(context: Context) {
            if (!ParkingGate.hasLocationPermission(context)) return
            try {
                ContextCompat.startForegroundService(context, Intent(context, ParkingLocationService::class.java))
            } catch (_: Exception) {
                // Arka plandan başlatma engellenebilir; kapı yine fail-closed çalışır.
            }
        }

        private fun ensureChannel(context: Context) {
            val nm = context.getSystemService(NotificationManager::class.java) ?: return
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                nm.createNotificationChannel(
                    NotificationChannel(CHANNEL_ID, context.getString(R.string.notif_channel), NotificationManager.IMPORTANCE_LOW)
                )
            }
        }
    }
}
