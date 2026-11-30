package at.schoaf.ha_display

import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper

// Where the music plays: Android's choice, the tablet's speaker or one of
// the paired Bluetooth devices. Pairing and connecting stay with Android -
// a paired speaker connects itself when switched on; until then the tablet
// plays.
class AudioOutput(context: Context, private val onChange: () -> Unit) {
    private val context = context.applicationContext
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val bluetooth = (context.getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager?)?.adapter
    private val handler = Handler(Looper.getMainLooper())

    /** [AUTOMATIC], [SPEAKER] or a Bluetooth address. */
    var choice: String = AUTOMATIC
        set(value) {
            field = value
            onChange()
        }

    private val deviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(added: Array<out AudioDeviceInfo>) = onChange()
        override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>) = onChange()
    }

    private val bondReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = onChange()
    }

    init {
        audio.registerAudioDeviceCallback(deviceCallback, handler)
        context.registerReceiver(bondReceiver, IntentFilter(BluetoothDevice.ACTION_BOND_STATE_CHANGED))
    }

    /** The paired devices, for the choice: address, name, connected. */
    fun devices(): List<Map<String, Any>> {
        val connected = connectedBluetooth()
        val bonded = try {
            bluetooth?.bondedDevices.orEmpty()
        } catch (_: SecurityException) {
            // Bluetooth permission missing (README).
            emptySet()
        }
        return bonded.mapNotNull { device ->
            val name = runCatching { device.name }.getOrNull() ?: return@mapNotNull null
            mapOf(
                "address" to device.address,
                "name" to name,
                "isConnected" to connected.any { it.matches(device.address, name) },
            )
        }.sortedBy { it["name"] as String }
    }

    /** The output to play on now; null leaves it to Android. */
    fun preferred(): AudioDeviceInfo? = when (val choice = choice) {
        AUTOMATIC -> null
        SPEAKER -> outputs().firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER }
        else -> {
            val name = runCatching { bluetooth?.getRemoteDevice(choice)?.name }.getOrNull()
            // Not connected (yet): the tablet plays meanwhile.
            connectedBluetooth().firstOrNull { it.matches(choice, name) }
                ?: outputs().firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER }
        }
    }

    private fun outputs() = audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).toList()

    private fun connectedBluetooth() = outputs().filter { it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP }

    private fun AudioDeviceInfo.matches(address: String, name: String?): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && this.address.isNotEmpty()) {
            this.address.equals(address, ignoreCase = true)
        } else {
            productName?.toString() == name
        }

    fun dispose() {
        audio.unregisterAudioDeviceCallback(deviceCallback)
        runCatching { context.unregisterReceiver(bondReceiver) }
    }

    companion object {
        const val AUTOMATIC = ""
        const val SPEAKER = "speaker"
    }
}
