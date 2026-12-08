package com.candarnetwork.carbox

import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.asStateFlow

/** Telefon ile Android Auto ekranı arasında paylaşılan durum (aynı süreç içinde). */
object CarState {
    sealed interface Content {
        data object Home : Content
        data class Web(val url: String, val requestId: Long = System.nanoTime()) : Content
        data class Video(val url: String, val requestId: Long = System.nanoTime()) : Content
    }

    enum class Command { BACK, FORWARD, RELOAD, PLAY_PAUSE }

    private val _connected = MutableStateFlow(false)
    val connected: StateFlow<Boolean> = _connected.asStateFlow()

    private val _content = MutableStateFlow<Content>(Content.Home)
    val content: StateFlow<Content> = _content.asStateFlow()

    private val _commands = MutableSharedFlow<Command>(extraBufferCapacity = 8)
    val commands: SharedFlow<Command> = _commands.asSharedFlow()

    fun setConnected(value: Boolean) {
        _connected.value = value
        if (!value) ParkingGate.revokeConfirmation()
    }

    fun showHome() { _content.value = Content.Home }

    fun openWeb(url: String) {
        if (UrlRules.isAllowedWebUrl(url)) _content.value = Content.Web(url)
    }

    fun playVideo(url: String) {
        if (UrlRules.isDirectVideoUrl(url)) _content.value = Content.Video(url)
    }

    fun send(command: Command) { _commands.tryEmit(command) }
}
