package com.candarnetwork.carbox.car

import android.app.Presentation
import android.content.Context
import android.graphics.Rect
import android.os.Bundle
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.View
import android.webkit.WebView
import android.widget.Button
import android.widget.TextView
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import com.candarnetwork.carbox.BlockReason
import com.candarnetwork.carbox.CarState
import com.candarnetwork.carbox.GateState
import com.candarnetwork.carbox.ParkingGate
import com.candarnetwork.carbox.R
import com.candarnetwork.carbox.UrlRules
import com.candarnetwork.carbox.WebSetup
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * Araç ekranındaki içerik: ana sayfa (YouTube/Google), WebView, ExoPlayer ve kilit ekranı.
 * Park kapısı izin vermediği sürece içerik gizlenir, web medyası ve video durdurulur (fail-closed).
 */
class CarPresentation(context: Context, display: android.view.Display) :
    Presentation(context, display, R.style.Theme_CarBox_Car) {

    private var scope: CoroutineScope? = null
    private lateinit var root: View
    private lateinit var contentContainer: View
    private lateinit var homePanel: View
    private lateinit var webView: WebView
    private lateinit var playerView: PlayerView
    private lateinit var blockedPanel: View
    private lateinit var blockedReason: TextView
    private var player: ExoPlayer? = null
    private var currentContent: CarState.Content = CarState.Content.Home
    private var gateAllowed = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.car_content)
        root = findViewById(R.id.car_root)
        contentContainer = findViewById(R.id.car_content_container)
        homePanel = findViewById(R.id.car_home)
        webView = findViewById(R.id.car_web_view)
        playerView = findViewById(R.id.car_player_view)
        blockedPanel = findViewById(R.id.car_blocked)
        blockedReason = findViewById(R.id.car_blocked_reason)

        findViewById<Button>(R.id.car_youtube).setOnClickListener { CarState.openWeb(UrlRules.YOUTUBE) }
        findViewById<Button>(R.id.car_google).setOnClickListener { CarState.openWeb(UrlRules.GOOGLE) }

        WebSetup.configure(webView, allowAutoplay = true, onPageFinished = { applyWebGuard() })

        // Başlangıç: kapalı (fail-closed) — ilk durum gelene kadar içerik görünmez.
        applyGate(GateState(BlockReason.NO_FIX, false, null))
    }

    override fun onStart() {
        super.onStart()
        val s = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
        scope = s
        s.launch { ParkingGate.state.collect { applyGate(it) } }
        s.launch { CarState.content.collect { show(it) } }
        s.launch { CarState.commands.collect { handle(it) } }
    }

    override fun onStop() {
        scope?.cancel()
        scope = null
        pauseEverything()
        player?.release()
        player = null
        playerView.player = null
        webView.destroy()
        super.onStop()
    }

    fun setVisibleArea(area: Rect) {
        if (!::root.isInitialized) return
        val w = root.width.takeIf { it > 0 } ?: display.mode.physicalWidth
        val h = root.height.takeIf { it > 0 } ?: display.mode.physicalHeight
        root.setPadding(area.left, area.top, (w - area.right).coerceAtLeast(0), (h - area.bottom).coerceAtLeast(0))
    }

    // --- Park kapısı ---

    private fun applyGate(state: GateState) {
        gateAllowed = state.contentAllowed
        if (!state.contentAllowed) {
            pauseEverything()
            webView.onPause()
            contentContainer.visibility = View.INVISIBLE
            blockedReason.text = state.blockReason?.let { context.getString(it.messageRes) } ?: ""
            blockedPanel.visibility = View.VISIBLE
        } else {
            blockedPanel.visibility = View.GONE
            contentContainer.visibility = View.VISIBLE
            webView.onResume()
        }
        applyWebGuard()
    }

    /** Sayfaya, kapı kapalıyken her türlü medya oynatmayı anında durduran bir dinleyici ekler. */
    private fun applyWebGuard() {
        val blocked = if (gateAllowed) "false" else "true"
        webView.evaluateJavascript(
            """
            (function() {
              window.__carboxBlocked = $blocked;
              if (!window.__carboxGuard) {
                window.__carboxGuard = true;
                document.addEventListener('play', function(e) {
                  if (window.__carboxBlocked) { try { e.target.pause(); } catch (x) {} }
                }, true);
              }
              if (window.__carboxBlocked) {
                document.querySelectorAll('video,audio').forEach(function(m) { try { m.pause(); } catch (x) {} });
              }
            })();
            """.trimIndent(),
            null,
        )
    }

    private fun pauseEverything() {
        player?.pause()
        if (::webView.isInitialized) {
            webView.evaluateJavascript(
                "document.querySelectorAll('video,audio').forEach(function(m){try{m.pause();}catch(x){}});",
                null,
            )
        }
    }

    // --- İçerik ---

    private fun show(content: CarState.Content) {
        currentContent = content
        homePanel.visibility = if (content is CarState.Content.Home) View.VISIBLE else View.GONE
        webView.visibility = if (content is CarState.Content.Web) View.VISIBLE else View.GONE
        playerView.visibility = if (content is CarState.Content.Video) View.VISIBLE else View.GONE
        when (content) {
            is CarState.Content.Home -> pauseEverything()
            is CarState.Content.Web -> {
                player?.pause()
                webView.loadUrl(content.url)
            }
            is CarState.Content.Video -> {
                pauseEverything()
                val p = player ?: ExoPlayer.Builder(context).build().also {
                    player = it
                    playerView.player = it
                }
                p.setMediaItem(MediaItem.fromUri(content.url))
                p.prepare()
                // Yalnızca kapı açıkken oynat; kapalıysa kullanıcı açıldıktan sonra Oynat'a basar.
                p.playWhenReady = gateAllowed
            }
        }
    }

    private fun handle(command: CarState.Command) {
        when (command) {
            CarState.Command.BACK -> if (currentContent is CarState.Content.Web && webView.canGoBack()) webView.goBack()
            CarState.Command.FORWARD -> if (currentContent is CarState.Content.Web && webView.canGoForward()) webView.goForward()
            CarState.Command.RELOAD -> if (currentContent is CarState.Content.Web) webView.reload()
            CarState.Command.PLAY_PAUSE -> togglePlayPause()
        }
    }

    private fun togglePlayPause() {
        if (!gateAllowed) return
        when (currentContent) {
            is CarState.Content.Video -> player?.let {
                if (it.isPlaying) it.pause() else {
                    if (it.playbackState == Player.STATE_ENDED) it.seekTo(0)
                    it.play()
                }
            }
            is CarState.Content.Web -> webView.evaluateJavascript(
                "(function(){var v=document.querySelector('video');if(!v)return;if(v.paused){v.play();}else{v.pause();}})();",
                null,
            )
            is CarState.Content.Home -> Unit
        }
    }

    // --- Dokunma ---

    fun dispatchTap(x: Float, y: Float) {
        val target = window?.decorView ?: return
        val downTime = SystemClock.uptimeMillis()
        for ((action, time) in listOf(MotionEvent.ACTION_DOWN to downTime, MotionEvent.ACTION_UP to downTime + 50)) {
            val ev = MotionEvent.obtain(downTime, time, action, x, y, 0)
            ev.source = InputDevice.SOURCE_TOUCHSCREEN
            target.dispatchTouchEvent(ev)
            ev.recycle()
        }
    }

    fun scrollBy(dx: Float, dy: Float) {
        if (currentContent is CarState.Content.Web && gateAllowed) webView.scrollBy(dx.toInt(), dy.toInt())
    }
}
