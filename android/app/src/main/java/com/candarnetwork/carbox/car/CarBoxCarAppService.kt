package com.candarnetwork.carbox.car

import android.content.Intent
import androidx.car.app.CarAppService
import androidx.car.app.Screen
import androidx.car.app.Session
import androidx.car.app.validation.HostValidator
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import com.candarnetwork.carbox.CarState
import com.candarnetwork.carbox.ParkingGate
import com.candarnetwork.carbox.ParkingLocationService

/**
 * Android Auto giriş noktası (Car App Library, "navigation" kategorisi).
 * Kişisel kullanım: tüm Android Auto ana bilgisayarlarına izin verilir.
 */
class CarBoxCarAppService : CarAppService() {
    override fun createHostValidator(): HostValidator = HostValidator.ALLOW_ALL_HOSTS_VALIDATOR

    @Suppress("DEPRECATION")
    override fun onCreateSession(): Session = CarBoxSession()
}

class CarBoxSession : Session() {
    init {
        lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onCreate(owner: LifecycleOwner) {
                CarState.setConnected(true)
                ParkingGate.acquire(carContext, HOLDER)
                // Kullanıcı daha önce izin verdiyse kilitli telefonda da ölçüm sürsün.
                if (ParkingGate.state.value.userConfirmedParked) ParkingLocationService.start(carContext)
            }

            override fun onDestroy(owner: LifecycleOwner) {
                ParkingGate.release(HOLDER)
                CarState.setConnected(false) // onayı da geri alır
                CarState.showHome()
            }
        })
    }

    override fun onCreateScreen(intent: Intent): Screen = CarBoxScreen(carContext)

    private companion object {
        const val HOLDER = "car"
    }
}
