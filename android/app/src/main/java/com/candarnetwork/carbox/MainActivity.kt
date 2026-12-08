package com.candarnetwork.carbox

import android.Manifest
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.inputmethod.EditorInfo
import android.webkit.WebView
import android.widget.Button
import android.widget.EditText
import android.widget.TextView
import android.widget.Toast
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import androidx.media3.common.MediaItem
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.launch

/** Telefon arayüzü: tarayıcı, video oynatıcı, araç ekranına gönderme ve "Park hâlindeyim". */
class MainActivity : AppCompatActivity() {
    private lateinit var webView: WebView
    private lateinit var playerView: PlayerView
    private var player: ExoPlayer? = null

    private lateinit var carStatus: TextView
    private lateinit var gateStatus: TextView
    private lateinit var gateReason: TextView
    private lateinit var speedText: TextView
    private lateinit var parkButton: Button
    private lateinit var sendPageButton: Button
    private lateinit var playOnCarButton: Button
    private lateinit var addressField: EditText
    private lateinit var videoField: EditText

    private val permissionRequest = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { ParkingGate.onPermissionChanged() }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        webView = findViewById(R.id.web_view)
        playerView = findViewById(R.id.player_view)
        carStatus = findViewById(R.id.car_status)
        gateStatus = findViewById(R.id.gate_status)
        gateReason = findViewById(R.id.gate_reason)
        speedText = findViewById(R.id.speed_text)
        parkButton = findViewById(R.id.park_button)
        sendPageButton = findViewById(R.id.send_page_button)
        playOnCarButton = findViewById(R.id.play_on_car_button)
        addressField = findViewById(R.id.address_field)
        videoField = findViewById(R.id.video_field)

        WebSetup.configure(webView, allowAutoplay = false, onPageFinished = { url ->
            if (url != null && webView.visibility == View.VISIBLE) addressField.setText(url)
        })
        if (savedInstanceState == null) webView.loadUrl(UrlRules.YOUTUBE)

        findViewById<Button>(R.id.youtube_button).setOnClickListener { openWeb(UrlRules.YOUTUBE) }
        findViewById<Button>(R.id.google_button).setOnClickListener { openWeb(UrlRules.GOOGLE) }

        val searchField = findViewById<EditText>(R.id.search_field)
        val doSearch = {
            val q = searchField.text.toString().trim()
            if (q.isNotEmpty()) openWeb(UrlRules.youTubeSearch(q))
        }
        findViewById<Button>(R.id.search_button).setOnClickListener { doSearch() }
        searchField.setOnEditorActionListener { _, id, _ ->
            if (id == EditorInfo.IME_ACTION_SEARCH) { doSearch(); true } else false
        }

        val go = { UrlRules.fromAddressBar(addressField.text.toString())?.let { openWeb(it) } }
        findViewById<Button>(R.id.go_button).setOnClickListener { go() }
        addressField.setOnEditorActionListener { _, id, _ ->
            if (id == EditorInfo.IME_ACTION_GO) { go(); true } else false
        }

        findViewById<Button>(R.id.back_button).setOnClickListener { if (webView.canGoBack()) webView.goBack() }
        findViewById<Button>(R.id.forward_button).setOnClickListener { if (webView.canGoForward()) webView.goForward() }
        findViewById<Button>(R.id.reload_button).setOnClickListener { webView.reload() }
        sendPageButton.setOnClickListener {
            val url = webView.url
            if (url != null && UrlRules.isAllowedWebUrl(url)) {
                CarState.openWeb(url)
                Toast.makeText(this, R.string.sent_to_car, Toast.LENGTH_SHORT).show()
            }
        }

        findViewById<Button>(R.id.sample_button).setOnClickListener { videoField.setText(UrlRules.SAMPLE_HLS) }
        findViewById<Button>(R.id.play_on_phone_button).setOnClickListener {
            validVideoUrl()?.let { playOnPhone(it) }
        }
        playOnCarButton.setOnClickListener {
            validVideoUrl()?.let {
                CarState.playVideo(it)
                Toast.makeText(this, R.string.sent_to_car, Toast.LENGTH_SHORT).show()
            }
        }

        parkButton.setOnClickListener {
            if (ParkingGate.state.value.userConfirmedParked) {
                ParkingGate.revokeConfirmation()
            } else if (!ParkingGate.hasLocationPermission(this)) {
                requestPermissions()
            } else {
                ParkingGate.confirmParked()
                ParkingLocationService.start(this)
            }
        }

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                when {
                    playerView.visibility == View.VISIBLE -> showWeb()
                    webView.canGoBack() -> webView.goBack()
                    else -> { isEnabled = false; onBackPressedDispatcher.onBackPressed() }
                }
            }
        })

        lifecycleScope.launch {
            repeatOnLifecycle(Lifecycle.State.STARTED) {
                combine(ParkingGate.state, CarState.connected) { g, c -> g to c }.collect { (gate, connected) ->
                    render(gate, connected)
                }
            }
        }

        if (!ParkingGate.hasLocationPermission(this)) requestPermissions()
    }

    override fun onStart() {
        super.onStart()
        ParkingGate.acquire(this, HOLDER)
        webView.onResume()
    }

    override fun onStop() {
        ParkingGate.release(HOLDER)
        webView.onPause()
        player?.pause()
        super.onStop()
    }

    override fun onDestroy() {
        player?.release()
        player = null
        webView.destroy()
        super.onDestroy()
    }

    private fun requestPermissions() {
        val perms = mutableListOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        if (Build.VERSION.SDK_INT >= 33) perms += Manifest.permission.POST_NOTIFICATIONS
        Toast.makeText(this, R.string.location_rationale, Toast.LENGTH_LONG).show()
        permissionRequest.launch(perms.toTypedArray())
    }

    private fun render(gate: GateState, connected: Boolean) {
        carStatus.setText(if (connected) R.string.car_connected else R.string.car_not_connected)
        carStatus.setTextColor(ContextCompat.getColor(this, if (connected) R.color.ok else R.color.muted))
        gateStatus.setText(if (gate.contentAllowed) R.string.content_allowed else R.string.driving_locked)
        gateStatus.setTextColor(ContextCompat.getColor(this, if (gate.contentAllowed) R.color.ok else R.color.warn))
        gateReason.text = gate.blockReason?.let { getString(it.messageRes) } ?: ""
        gateReason.visibility = if (gate.blockReason == null) View.GONE else View.VISIBLE
        speedText.text = gate.speedKmh?.let { getString(R.string.speed_format, it) } ?: getString(R.string.speed_unknown)
        parkButton.setText(if (gate.userConfirmedParked) R.string.revoke_parked else R.string.confirm_parked)
        sendPageButton.isEnabled = connected
        playOnCarButton.isEnabled = connected
    }

    private fun openWeb(url: String) {
        showWeb()
        webView.loadUrl(url)
        addressField.setText(url)
    }

    private fun showWeb() {
        player?.pause()
        playerView.visibility = View.GONE
        webView.visibility = View.VISIBLE
    }

    private fun validVideoUrl(): String? {
        val url = videoField.text.toString().trim()
        if (!UrlRules.isDirectVideoUrl(url)) {
            Toast.makeText(this, R.string.invalid_video, Toast.LENGTH_LONG).show()
            return null
        }
        return url
    }

    private fun playOnPhone(url: String) {
        val p = player ?: ExoPlayer.Builder(this).build().also {
            player = it
            playerView.player = it
        }
        webView.onPause()
        webView.visibility = View.GONE
        playerView.visibility = View.VISIBLE
        p.setMediaItem(MediaItem.fromUri(url))
        p.prepare()
        p.play()
    }

    companion object {
        private const val HOLDER = "phone"
    }
}
