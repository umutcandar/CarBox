package com.candarnetwork.carbox

import android.annotation.SuppressLint
import android.graphics.Bitmap
import android.webkit.CookieManager
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient

/** Telefon ve araç WebView'leri için ortak ayarlar. Çerezler süreç genelinde ortaktır. */
object WebSetup {
    @SuppressLint("SetJavaScriptEnabled")
    fun configure(
        webView: WebView,
        allowAutoplay: Boolean,
        onPageStarted: (String?) -> Unit = {},
        onPageFinished: (String?) -> Unit = {},
    ) {
        with(webView.settings) {
            javaScriptEnabled = true
            domStorageEnabled = true
            mediaPlaybackRequiresUserGesture = !allowAutoplay
            loadWithOverviewMode = true
            useWideViewPort = true
            builtInZoomControls = false
            mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
        }
        CookieManager.getInstance().setAcceptCookie(true)
        CookieManager.getInstance().setAcceptThirdPartyCookies(webView, true)
        webView.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                // Yalnızca http(s) sayfaları bu WebView'de açılır; intent://, market:// vb. engellenir.
                val scheme = request.url.scheme?.lowercase()
                return scheme != "https" && scheme != "http"
            }

            override fun onPageStarted(view: WebView, url: String?, favicon: Bitmap?) = onPageStarted(url)
            override fun onPageFinished(view: WebView, url: String?) = onPageFinished(url)
        }
    }
}
