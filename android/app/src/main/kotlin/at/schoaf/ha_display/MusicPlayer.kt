package at.schoaf.ha_display

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.os.Build
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.ktor.client.HttpClient
import io.ktor.client.engine.okhttp.OkHttp
import io.ktor.client.plugins.websocket.WebSockets
import io.music_assistant.sendspin.SendspinPlayer
import io.music_assistant.sendspin.api.AudioCodec
import io.music_assistant.sendspin.api.DeviceInfo
import io.music_assistant.sendspin.api.Endpoint
import io.music_assistant.sendspin.api.LocalPlayerConfig
import io.music_assistant.sendspin.api.PlayerState
import io.music_assistant.sendspin.api.PlayerVolume
import io.music_assistant.sendspin.api.SendspinDeps
import io.music_assistant.sendspin.api.SendspinPlayer as Player
import io.music_assistant.sendspin.api.VolumeState
import io.music_assistant.sendspin.api.WireVersion
import io.music_assistant.sendspin.android.AndroidDecoderFactory
import io.music_assistant.sendspin.android.AudioTrackSink
import io.music_assistant.sendspin.android.ElapsedRealtimeClock
import io.music_assistant.sendspin.android.SharedPreferencesSendspinKeyStore
import io.music_assistant.sendspin.android.connectivityOnline
import io.music_assistant.sendspin.android.sendspinAudioDispatcher
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlin.math.roundToInt

// The tablet as a Music Assistant player (Sendspin), so no other app is
// needed. MA sets the media volume; the keys report back. The player pairs
// once: its pairing token is shown in the settings and pasted into MA.
class MusicPlayer(context: Context, private val channel: MethodChannel) :
    MethodChannel.MethodCallHandler {
    private val context = context.applicationContext
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private val config = MutableStateFlow<LocalPlayerConfig?>(null)
    private val http by lazy { HttpClient(OkHttp) { install(WebSockets) } }
    private var player: Player? = null
    private var volume: MediaVolume? = null
    private var retry: Job? = null

    /** Handed over by the player while it is unpaired. */
    private var pairingToken: String? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "configure" -> result.success(
                configure(
                    server = call.argument<String>("server").orEmpty(),
                    name = call.argument<String>("name").orEmpty(),
                ),
            )
            "pairingToken" -> result.success(pairingToken)
            else -> result.notImplemented()
        }
    }

    /** An empty [server] stops the player. False where Android is too old for it. */
    private fun configure(server: String, name: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return false
        retry?.cancel()
        if (server.isBlank()) {
            config.value = null
            return true
        }
        val endpoint = Endpoint.WebSocket(url = sendspinUrl(server), wire = WireVersion.SPEC_1_0)
        val next = LocalPlayerConfig(
            endpoint = endpoint,
            deviceName = name.ifBlank { "HA Display" },
            codecPreference = listOf(AudioCodec.FLAC, AudioCodec.OPUS),
            bufferSeconds = 5,
            userDelayMs = 0,
        )
        // Same endpoint instance unless it changed, so no needless reconnect.
        val current = config.value
        config.value = if (current?.endpoint == endpoint) next.copy(endpoint = current.endpoint) else next
        if (player == null) start()
        return true
    }

    private fun start() {
        val volume = MediaVolume(context).also { this.volume = it }
        val deps = SendspinDeps(
            sink = AudioTrackSink(context, ElapsedRealtimeClock),
            decoders = AndroidDecoderFactory(),
            keyStore = SharedPreferencesSendspinKeyStore(context),
            httpClient = http,
            online = connectivityOnline(context, scope),
            approvePairing = { token ->
                // Approved by a person in MA, with this token pasted there.
                withContext(Dispatchers.Main) {
                    pairingToken = token
                    channel.invokeMethod("pairingToken", token)
                }
            },
            audioDispatcher = sendspinAudioDispatcher(),
            deviceInfo = DeviceInfo(
                productName = "HA Display",
                manufacturer = Build.MANUFACTURER,
                softwareVersion = BuildConfig.VERSION_NAME,
            ),
            clock = ElapsedRealtimeClock,
            volume = volume,
        )
        val player = SendspinPlayer(config, deps, scope).also { this.player = it }
        scope.launch {
            player.state.collect { state ->
                Log.i(TAG, "player: $state")
                channel.invokeMethod("state", describe(state))
                if (state is PlayerState.Failed) retryLater()
            }
        }
    }

    /**
     * A failed player stays failed until its config changes - but pairing in MA
     * needs it to come back, so it tries again after a while.
     */
    private fun retryLater() {
        val failed = config.value ?: return
        retry?.cancel()
        retry = scope.launch {
            delay(RETRY_MILLIS)
            config.value = null
            config.value = failed
        }
    }

    fun dispose() {
        retry?.cancel()
        config.value = null
        volume?.dispose()
        scope.cancel()
        http.close()
    }

    private companion object {
        const val TAG = "MusicPlayer"
        const val RETRY_MILLIS = 30_000L

        /** A host gets the port and path of MA's Sendspin server; a URL stays as it is. */
        fun sendspinUrl(server: String): String {
            val trimmed = server.trim().trimEnd('/')
            if ("://" in trimmed) {
                return trimmed.replaceFirst("https://", "wss://").replaceFirst("http://", "ws://")
            }
            val host = if (':' in trimmed) trimmed else "$trimmed:8927"
            return "ws://$host/sendspin"
        }

        fun describe(state: PlayerState): String = when (state) {
            PlayerState.Disabled -> "off"
            is PlayerState.Connecting, is PlayerState.Reconnecting -> "connecting"
            is PlayerState.Connected -> "connected"
            is PlayerState.Failed -> "failed: ${state.cause}"
        }
    }
}

// The media volume as Sendspin's 0-100 plus mute; the keys and other apps
// change it too, so it follows Android's broadcast.
private class MediaVolume(private val context: Context) : PlayerVolume {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val maximum = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)

    /** The last volume MA set: kept while Android's step for it holds, so MA's slider stays put. */
    private var lastSet: Int? = null
    private val _state = MutableStateFlow(read())
    override val state: StateFlow<VolumeState> = _state.asStateFlow()

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            _state.value = read()
        }
    }

    init {
        context.registerReceiver(
            receiver,
            IntentFilter().apply {
                addAction(VOLUME_CHANGED)
                addAction(MUTE_CHANGED)
            },
        )
    }

    private fun read(): VolumeState {
        val level = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
        val set = lastSet
        val volume = if (set != null && toLevel(set) == level) set else (level * 100.0 / maximum).roundToInt()
        return VolumeState(volume, audio.isStreamMute(AudioManager.STREAM_MUSIC))
    }

    private fun toLevel(volume: Int) = (volume * maximum / 100.0).roundToInt()

    override fun setVolume(volume: Int) {
        lastSet = volume
        audio.setStreamVolume(AudioManager.STREAM_MUSIC, toLevel(volume), 0)
        _state.value = read()
    }

    override fun setMuted(muted: Boolean) {
        audio.adjustStreamVolume(
            AudioManager.STREAM_MUSIC,
            if (muted) AudioManager.ADJUST_MUTE else AudioManager.ADJUST_UNMUTE,
            0,
        )
        _state.value = read()
    }

    fun dispose() = context.unregisterReceiver(receiver)

    private companion object {
        const val VOLUME_CHANGED = "android.media.VOLUME_CHANGED_ACTION"
        const val MUTE_CHANGED = "android.media.STREAM_MUTE_CHANGED_ACTION"
    }
}
