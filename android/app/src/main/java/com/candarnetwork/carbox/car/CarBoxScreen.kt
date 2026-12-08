package com.candarnetwork.carbox.car

import androidx.annotation.DrawableRes
import androidx.annotation.StringRes
import androidx.car.app.AppManager
import androidx.car.app.CarContext
import androidx.car.app.Screen
import androidx.car.app.model.Action
import androidx.car.app.model.ActionStrip
import androidx.car.app.model.CarIcon
import androidx.car.app.model.Template
import androidx.car.app.navigation.model.NavigationTemplate
import androidx.core.graphics.drawable.IconCompat
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import com.candarnetwork.carbox.CarState
import com.candarnetwork.carbox.R

/**
 * Araç ekranı. NavigationTemplate'in harita yüzeyi tüm ekranı kaplar; CarBox içeriği bu yüzeye
 * [CarSurfaceRenderer] ile çizilir. Üst köşedeki büyük düğmeler Android Auto'nun kendi düğmeleridir.
 */
class CarBoxScreen(carContext: CarContext) : Screen(carContext) {
    private val renderer = CarSurfaceRenderer(carContext)

    init {
        lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onCreate(owner: LifecycleOwner) {
                carContext.getCarService(AppManager::class.java).setSurfaceCallback(renderer)
            }

            override fun onDestroy(owner: LifecycleOwner) {
                carContext.getCarService(AppManager::class.java).setSurfaceCallback(null)
                renderer.release()
            }
        })
    }

    override fun onGetTemplate(): Template {
        val actionStrip = ActionStrip.Builder()
            .addAction(action(R.drawable.ic_home, R.string.home) { CarState.showHome() })
            .addAction(action(R.drawable.ic_back, R.string.back) { CarState.send(CarState.Command.BACK) })
            .addAction(action(R.drawable.ic_forward, R.string.forward) { CarState.send(CarState.Command.FORWARD) })
            .addAction(action(R.drawable.ic_reload, R.string.reload) { CarState.send(CarState.Command.RELOAD) })
            .build()
        val mapActionStrip = ActionStrip.Builder()
            .addAction(action(R.drawable.ic_play_pause) { CarState.send(CarState.Command.PLAY_PAUSE) })
            .addAction(Action.PAN)
            .build()
        return NavigationTemplate.Builder()
            .setActionStrip(actionStrip)
            .setMapActionStrip(mapActionStrip)
            .build()
    }

    /**
     * Üst düğme şeridinde simge + başlık (Android Auto en fazla 4 düğmeye izin verir); harita şeridinde
     * yalnızca simge kullanılır.
     */
    private fun action(@DrawableRes icon: Int, @StringRes title: Int? = null, onClick: () -> Unit): Action {
        val builder = Action.Builder()
            .setIcon(CarIcon.Builder(IconCompat.createWithResource(carContext, icon)).build())
            .setOnClickListener { onClick() }
        if (title != null) builder.setTitle(carContext.getString(title))
        return builder.build()
    }
}
