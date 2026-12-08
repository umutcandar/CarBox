package com.candarnetwork.carbox

import android.net.Uri

object UrlRules {
    const val YOUTUBE = "https://m.youtube.com"
    const val GOOGLE = "https://www.google.com"
    const val SAMPLE_HLS = "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8"

    fun isAllowedWebUrl(url: String): Boolean {
        val uri = Uri.parse(url)
        return uri.scheme == "https" && !uri.host.isNullOrEmpty()
    }

    fun isDirectVideoUrl(url: String): Boolean {
        val uri = Uri.parse(url.trim())
        val path = uri.path?.lowercase() ?: return false
        return uri.scheme == "https" && !uri.host.isNullOrEmpty() &&
            (path.endsWith(".mp4") || path.endsWith(".m3u8"))
    }

    fun youTubeSearch(query: String): String =
        Uri.parse("https://m.youtube.com/results").buildUpon()
            .appendQueryParameter("search_query", query).build().toString()

    fun googleSearch(query: String): String =
        Uri.parse("https://www.google.com/search").buildUpon()
            .appendQueryParameter("q", query).build().toString()

    /** Adres çubuğu: adres gibi görünüyorsa HTTPS adresi, değilse Google araması. */
    fun fromAddressBar(input: String): String? {
        val value = input.trim()
        if (value.isEmpty()) return null
        if (value.contains(' ') || (!value.contains('.') && !value.contains("://"))) return googleSearch(value)
        val candidate = if (value.contains("://")) value else "https://$value"
        return if (isAllowedWebUrl(candidate)) candidate else googleSearch(value)
    }
}
