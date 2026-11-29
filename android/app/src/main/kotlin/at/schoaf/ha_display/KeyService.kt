package at.schoaf.ha_display

import android.accessibilityservice.AccessibilityService
import android.util.Log
import android.view.accessibility.AccessibilityEvent

// The tablet's keys sit behind the wall frame. This service presses Back,
// Home and Recent apps for Home Assistant - Android's own navigation bar
// covers them on screen. It reads nothing from other apps. Also keeps the
// process alive after the kiosk ended.
class KeyService : AccessibilityService() {
    override fun onServiceConnected() {
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) = Unit

    override fun onInterrupt() = Unit

    override fun onDestroy() {
        instance = null
        super.onDestroy()
    }

    companion object {
        private const val TAG = "KeyService"
        private val actions = mapOf(
            "back" to GLOBAL_ACTION_BACK,
            "home" to GLOBAL_ACTION_HOME,
            "recents" to GLOBAL_ACTION_RECENTS,
        )
        private var instance: KeyService? = null

        fun press(key: String): Boolean {
            val service = instance
            val action = actions[key]
            if (service == null || action == null) {
                Log.w(TAG, "can't press $key - service running: ${service != null}")
                return false
            }
            return service.performGlobalAction(action)
        }
    }
}
