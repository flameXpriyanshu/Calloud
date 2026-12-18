package com.visioapps.calloud

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.KeyEvent
import android.view.WindowManager
import com.visioapps.calloud.bridge.CallStateHub
import com.visioapps.calloud.bridge.CallsMethodHandler
import com.visioapps.calloud.bridge.ChannelNames
import com.visioapps.calloud.bridge.DataChangeHub
import com.visioapps.calloud.bridge.DataMethodHandler
import com.visioapps.calloud.bridge.LaunchRoutes
import com.visioapps.calloud.bridge.NavigationHub
import com.visioapps.calloud.bridge.SystemMethodHandler
import com.visioapps.calloud.telecom.CallManager
import com.visioapps.calloud.telecom.HardwareKeyAnswer
import com.visioapps.calloud.whatsapp.WhatsAppCallManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

// The single Android screen that shows the whole Flutter UI and links it to the phone system.
class MainActivity : FlutterActivity() {

    companion object {
        // The screen that is alive right now (used by services to reach the UI).
        @Volatile
        var current: MainActivity? = null
            private set

        // True while the app is visible in front of the user.
        @Volatile
        var isInForeground: Boolean = false
            private set
    }

    private var systemHandler: SystemMethodHandler? = null

    // True when a call brought this screen up over another app or the lock screen (so Hide goes back there).
    var openedForCall = false
        private set

    override fun onCreate(savedInstanceState: Bundle?) {
        current = this
        applyCallWindowFlags()
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) handleLaunchIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, ChannelNames.CALLS).setMethodCallHandler(CallsMethodHandler(this))
        MethodChannel(messenger, ChannelNames.DATA).setMethodCallHandler(DataMethodHandler(applicationContext))
        val system = SystemMethodHandler(this)
        systemHandler = system
        MethodChannel(messenger, ChannelNames.SYSTEM).setMethodCallHandler(system)
        EventChannel(messenger, ChannelNames.CALL_EVENTS).setStreamHandler(CallStateHub.streamHandler)
        EventChannel(messenger, ChannelNames.NAVIGATION_EVENTS).setStreamHandler(NavigationHub.streamHandler)
        EventChannel(messenger, ChannelNames.DATA_EVENTS).setStreamHandler(DataChangeHub.streamHandler)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // The Flutter side is going away, so stop sending it events.
        CallStateHub.detach()
        NavigationHub.detach()
        DataChangeHub.detach()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        applyCallWindowFlags()
        handleLaunchIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        isInForeground = true
    }

    override fun onPause() {
        isInForeground = false
        super.onPause()
    }

    override fun onStop() {
        // The app left the screen; next time it is opened by the user, not by a call.
        openedForCall = false
        super.onStop()
    }

    override fun onDestroy() {
        if (current === this) current = null
        isInForeground = false
        super.onDestroy()
    }

    // Volume Up answers a ringing call when Android passes the key to the app.
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP && HardwareKeyAnswer.isSomethingRinging()) {
            if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) {
                HardwareKeyAnswer.answerIfRinging(this)
            }
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (systemHandler?.onActivityResult(requestCode) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        systemHandler?.onPermissionsResult(requestCode)
    }

    // Shows this screen over the lock screen (and wakes the display) only while a call needs it.
    fun applyCallWindowFlags() {
        val callOnScreen = CallManager.hasCalls() || WhatsAppCallManager.isRinging()
        val ringing = HardwareKeyAnswer.isSomethingRinging()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(callOnScreen)
            setTurnScreenOn(callOnScreen)
        } else {
            @Suppress("DEPRECATION")
            val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (callOnScreen) window.addFlags(flags) else window.clearFlags(flags)
        }
        if (ringing) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
    }

    // Reads why the app was opened (call screen, missed calls, a tel: link) and tells Flutter.
    private fun handleLaunchIntent(intent: Intent?) {
        if (intent == null) return
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return

        if (intent.getStringExtra(LaunchRoutes.EXTRA_ACTION) == LaunchRoutes.ACTION_ANSWER) {
            HardwareKeyAnswer.answerIfRinging(this)
        }

        val route = intent.getStringExtra(LaunchRoutes.EXTRA_ROUTE)
        if (route == LaunchRoutes.INCOMING_CALL || route == LaunchRoutes.ONGOING_CALL) openedForCall = true
        if (route != null) {
            NavigationHub.post(
                mapOf(
                    "route" to route,
                    "fromBackground" to intent.getBooleanExtra(LaunchRoutes.EXTRA_FROM_BACKGROUND, false),
                ),
            )
        }

        if (intent.action == Intent.ACTION_DIAL || intent.action == Intent.ACTION_VIEW) {
            val number = intent.data?.takeIf { it.scheme == "tel" }?.schemeSpecificPart.orEmpty()
            NavigationHub.post(mapOf("route" to LaunchRoutes.DIALPAD, "number" to number))
        }

        // Clear the one-time instructions so they don't run again.
        intent.removeExtra(LaunchRoutes.EXTRA_ACTION)
        intent.removeExtra(LaunchRoutes.EXTRA_ROUTE)
        intent.action = Intent.ACTION_MAIN
        intent.data = null
    }
}
