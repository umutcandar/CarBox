package com.candarnetwork.carbox

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.annotation.MainThread
import androidx.annotation.StringRes
import androidx.core.content.ContextCompat
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** Araç ekranındaki içeriğin neden kapalı olduğu. */
enum class BlockReason(@param:StringRes val messageRes: Int) {
    PERMISSION(R.string.reason_permission),
    GPS_OFF(R.string.reason_gps_off),
    NO_FIX(R.string.reason_no_fix),
    MOVING(R.string.reason_moving),
    WAITING(R.string.reason_waiting),
    NOT_CONFIRMED(R.string.reason_not_confirmed),
}

data class GateState(
    /** null = araç ekranında içerik gösterilebilir. */
    val blockReason: BlockReason?,
    val userConfirmedParked: Boolean,
    val speedKmh: Double?,
) {
    val contentAllowed: Boolean get() = blockReason == null
}

/**
 * Fail-closed park kapısı. Araç ekranında web/video YALNIZCA şu koşulların hepsi aynı anda sağlanınca açılır:
 *  1. Hassas konum izni var ve GPS açık,
 *  2. son GPS ölçümü en fazla [MAX_FIX_AGE_MS] eski, hız ölçümü var, konum belirsizliği makul,
 *  3. hız [PARKED_MAX_KMH] altında ve en az [STILL_MS_BEFORE_UNLOCK] boyunca kesintisiz öyle,
 *  4. kullanıcı telefonda "Park hâlindeyim" onayını vermiş.
 * Herhangi biri bozulursa içerik hemen kapanır. [DRIVING_KMH] üstü hareket ya da Android Auto
 * bağlantısının kopması onayı geri alır. Bu kapıyı devre dışı bırakan bir ayar YOKTUR ve eklenmemelidir.
 *
 * Android Auto aracın vites/park bilgisini bu tür uygulamalara vermediği için hız telefonun GPS'inden gelir.
 */
object ParkingGate {
    const val PARKED_MAX_KMH = 1.0
    const val DRIVING_KMH = 5.0
    const val MAX_SPEED_ACCURACY_KMH = 5.0
    const val MAX_HORIZONTAL_ACCURACY_M = 65f
    const val MAX_FIX_AGE_MS = 5_000L
    const val STILL_MS_BEFORE_UNLOCK = 5_000L
    private const val TICK_MS = 1_000L

    private val _state = MutableStateFlow(GateState(BlockReason.NO_FIX, false, null))
    val state: StateFlow<GateState> = _state.asStateFlow()

    private val handler = Handler(Looper.getMainLooper())
    private var appContext: Context? = null
    private val holders = mutableSetOf<String>()
    private var listening = false
    private var lastLocation: Location? = null
    private var lastNotStillAt = SystemClock.elapsedRealtime()
    private var userConfirmed = false

    private val ticker = object : Runnable {
        override fun run() {
            evaluate()
            if (holders.isNotEmpty()) handler.postDelayed(this, TICK_MS)
        }
    }

    private val listener = object : LocationListener {
        override fun onLocationChanged(location: Location) = onLocation(location)
        override fun onProviderEnabled(provider: String) = evaluate()
        override fun onProviderDisabled(provider: String) {
            lastLocation = null
            evaluate()
        }
    }

    /** Bir bileşen (telefon ekranı, araç oturumu, servis) ölçüm istiyor. */
    @MainThread
    fun acquire(context: Context, holder: String) {
        appContext = context.applicationContext
        val wasEmpty = holders.isEmpty()
        holders += holder
        if (wasEmpty) {
            handler.removeCallbacks(ticker)
            handler.post(ticker)
        }
        startListeningIfPermitted()
        evaluate()
    }

    @MainThread
    fun release(holder: String) {
        holders -= holder
        if (holders.isEmpty()) {
            handler.removeCallbacks(ticker)
            stopListening()
            lastLocation = null
            evaluate()
        }
    }

    /** İzin verildikten sonra çağrılır. */
    @MainThread
    fun onPermissionChanged() {
        startListeningIfPermitted()
        evaluate()
    }

    @MainThread
    fun confirmParked() {
        userConfirmed = true
        evaluate()
    }

    @MainThread
    fun revokeConfirmation() {
        userConfirmed = false
        evaluate()
    }

    fun hasLocationPermission(context: Context): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    private fun startListeningIfPermitted() {
        val ctx = appContext ?: return
        if (listening || holders.isEmpty() || !hasLocationPermission(ctx)) return
        val lm = ctx.getSystemService(LocationManager::class.java) ?: return
        try {
            lm.requestLocationUpdates(LocationManager.GPS_PROVIDER, 500L, 0f, listener, Looper.getMainLooper())
            listening = true
        } catch (_: SecurityException) {
            listening = false
        } catch (_: IllegalArgumentException) {
            listening = false // GPS sağlayıcısı yok
        }
    }

    private fun stopListening() {
        val ctx = appContext ?: return
        if (!listening) return
        ctx.getSystemService(LocationManager::class.java)?.removeUpdates(listener)
        listening = false
    }

    private fun onLocation(location: Location) {
        lastLocation = location
        if (location.hasSpeed() && location.speed * 3.6 > DRIVING_KMH && userConfirmed) {
            // Gerçek sürüş: onay geri alınır, araç tekrar durunca yeniden onay gerekir.
            userConfirmed = false
        }
        evaluate()
    }

    private fun evaluate() {
        val now = SystemClock.elapsedRealtime()
        val reason = computeReason(now)
        val loc = lastLocation
        val speed = if (loc != null && loc.hasSpeed()) loc.speed * 3.6 else null
        val newState = GateState(reason, userConfirmed, speed)
        if (newState != _state.value) _state.value = newState
    }

    private fun computeReason(now: Long): BlockReason? {
        val ctx = appContext
        if (ctx == null || !hasLocationPermission(ctx)) {
            lastNotStillAt = now
            return BlockReason.PERMISSION
        }
        val lm = ctx.getSystemService(LocationManager::class.java)
        val gpsOn = try {
            lm?.isProviderEnabled(LocationManager.GPS_PROVIDER) == true
        } catch (_: Exception) {
            false
        }
        if (!gpsOn) {
            lastNotStillAt = now
            return BlockReason.GPS_OFF
        }
        if (!listening) startListeningIfPermitted()

        val loc = lastLocation
        val ageMs = if (loc == null) Long.MAX_VALUE
        else (SystemClock.elapsedRealtimeNanos() - loc.elapsedRealtimeNanos) / 1_000_000L
        val speedAccuracyOk = !loc.hasSpeedAccuracySafe() ||
            loc!!.speedAccuracyMetersPerSecond * 3.6 <= MAX_SPEED_ACCURACY_KMH
        if (loc == null || ageMs < 0 || ageMs > MAX_FIX_AGE_MS || !loc.hasSpeed() ||
            !loc.hasAccuracy() || loc.accuracy > MAX_HORIZONTAL_ACCURACY_M || !speedAccuracyOk
        ) {
            lastNotStillAt = now
            return BlockReason.NO_FIX
        }
        if (loc.speed * 3.6 >= PARKED_MAX_KMH) {
            lastNotStillAt = now
            return BlockReason.MOVING
        }
        if (now - lastNotStillAt < STILL_MS_BEFORE_UNLOCK) return BlockReason.WAITING
        if (!userConfirmed) return BlockReason.NOT_CONFIRMED
        return null
    }

    private fun Location?.hasSpeedAccuracySafe(): Boolean = this != null && hasSpeedAccuracy()
}
