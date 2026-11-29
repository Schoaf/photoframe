package io.music_assistant.sendspin.api

import kotlinx.coroutines.flow.StateFlow

/** Volume 0-100 and mute of the output, independent of each other. */
public data class VolumeState(public val volume: Int, public val muted: Boolean)

/**
 * The output's volume, for the server to set (HA Display addition). With it the player
 * offers the `volume` and `mute` commands and reports [state] in `client/state` - also
 * when the device's own keys change it.
 */
public interface PlayerVolume {
    public val state: StateFlow<VolumeState>

    public fun setVolume(volume: Int)

    public fun setMuted(muted: Boolean)
}
