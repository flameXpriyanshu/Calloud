package com.visioapps.calloud.util

import android.content.Context
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.util.Log
import kotlin.math.max
import kotlin.math.roundToInt

// Makes the caller announcement loud and clear: speech volume up, ringtone down, then restores both.
object AnnouncementAudio {

    private const val TAG = "AnnouncementAudio"
    private const val RING_DUCK_RATIO = 0.25
    private const val HEADPHONE_RATIO = 0.6
    private var savedMusicVolume: Int? = null
    private var savedRingVolume: Int? = null
    // How many speakers (a ringing call, the Settings test) still need the loud volume; restored when none do.
    private var users = 0

    // Prepares the volume; returns false when the phone is on silent/vibrate and that is not allowed.
    @Synchronized
    fun begin(ctx: Context, allowWhenSilent: Boolean): Boolean {
        val audio = ctx.getSystemService(AudioManager::class.java) ?: return true
        if (!allowWhenSilent && audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return false
        users++
        try {
            if (savedMusicVolume == null) {
                val current = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
                val maxVolume = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                val target = if (headphonesConnected(audio)) (maxVolume * HEADPHONE_RATIO).roundToInt() else maxVolume
                savedMusicVolume = current
                audio.setStreamVolume(AudioManager.STREAM_MUSIC, max(target, current), 0)
            }
            if (savedRingVolume == null && audio.ringerMode == AudioManager.RINGER_MODE_NORMAL) {
                val current = audio.getStreamVolume(AudioManager.STREAM_RING)
                val duck = max(1, (audio.getStreamMaxVolume(AudioManager.STREAM_RING) * RING_DUCK_RATIO).roundToInt())
                if (current > duck) {
                    savedRingVolume = current
                    audio.setStreamVolume(AudioManager.STREAM_RING, duck, 0)
                }
            }
        } catch (e: SecurityException) {
            Log.w(TAG, "Volume change not allowed (Do Not Disturb?)", e)
        }
        return true
    }

    // Puts the volumes back to what the user had, once nothing is speaking any more.
    @Synchronized
    fun end(ctx: Context) {
        if (users > 1) {
            users--
            return
        }
        users = 0
        val audio = ctx.getSystemService(AudioManager::class.java) ?: return
        try {
            savedMusicVolume?.let { audio.setStreamVolume(AudioManager.STREAM_MUSIC, it, 0) }
            savedRingVolume?.let { audio.setStreamVolume(AudioManager.STREAM_RING, it, 0) }
        } catch (e: SecurityException) {
            Log.w(TAG, "Could not restore volume", e)
        } finally {
            savedMusicVolume = null
            savedRingVolume = null
        }
    }

    private fun headphonesConnected(audio: AudioManager): Boolean =
        audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any {
            it.type == AudioDeviceInfo.TYPE_WIRED_HEADSET ||
                it.type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES ||
                it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                it.type == AudioDeviceInfo.TYPE_USB_HEADSET
        }
}
