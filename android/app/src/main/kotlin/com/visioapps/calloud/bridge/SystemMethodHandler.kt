package com.visioapps.calloud.bridge

import android.Manifest
import android.app.NotificationManager
import android.app.role.RoleManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.speech.tts.TextToSpeech
import android.telecom.TelecomManager
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.visioapps.calloud.MainActivity
import com.visioapps.calloud.util.AnnouncementAudio
import com.visioapps.calloud.util.PhoneActions
import com.visioapps.calloud.whatsapp.WhatsAppListenerService
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// Handles phone-level requests from Flutter: permissions, default phone app, settings screens, volume.
class SystemMethodHandler(private val activity: MainActivity) : MethodChannel.MethodCallHandler {

    companion object {
        private const val REQUEST_ROLE = 4101
        private const val REQUEST_PERMISSIONS = 4102
        private const val GOOGLE_TTS = "com.google.android.tts"

        // True when this app is the phone's default Phone app.
        fun isDefaultDialer(ctx: Context): Boolean =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ctx.getSystemService(RoleManager::class.java)?.isRoleHeld(RoleManager.ROLE_DIALER) == true
            } else {
                ctx.getSystemService(TelecomManager::class.java)?.defaultDialerPackage == ctx.packageName
            }
    }

    private var pendingRoleResult: MethodChannel.Result? = null
    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getSetupStatus" -> result.success(setupStatus())
            "requestDefaultDialer" -> requestDefaultDialer(result)
            "requestRuntimePermissions" -> requestPermissions(result)
            "openNotificationAccessSettings" -> open(result, notificationAccessIntent())
            "openOverlaySettings" -> open(
                result,
                Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:${activity.packageName}")),
            )
            "openFullScreenIntentSettings" -> open(result, fullScreenIntentSettings())
            "openAppSettings" -> open(
                result,
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${activity.packageName}")),
            )
            "openSpeechSetup" -> openSpeechSetup(result)
            "beginAnnouncementAudio" -> result.success(
                AnnouncementAudio.begin(activity, call.argument<Boolean>("allowWhenSilent") ?: false),
            )
            "endAnnouncementAudio" -> {
                AnnouncementAudio.end(activity)
                result.success(null)
            }
            "moveToBackground" -> {
                activity.moveTaskToBack(true)
                result.success(null)
            }
            "sendSms" -> result.success(PhoneActions.sendSms(activity, call.argument<String>("number").orEmpty()))
            "openContactCard" -> result.success(
                PhoneActions.openContactCard(activity, call.argument<String>("number").orEmpty()),
            )
            else -> result.notImplemented()
        }
    }

    // Called by MainActivity when the "set default phone app" dialog closes.
    fun onActivityResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_ROLE) return false
        pendingRoleResult?.success(isDefaultDialer(activity))
        pendingRoleResult = null
        return true
    }

    // Called by MainActivity when the permission pop-ups close.
    fun onPermissionsResult(requestCode: Int) {
        if (requestCode != REQUEST_PERMISSIONS) return
        pendingPermissionResult?.success(setupStatus())
        pendingPermissionResult = null
    }

    private fun setupStatus(): Map<String, Any?> = mapOf(
        "isDefaultDialer" to isDefaultDialer(activity),
        "phonePermission" to (granted(Manifest.permission.READ_PHONE_STATE) && granted(Manifest.permission.CALL_PHONE)),
        "callLogPermission" to (granted(Manifest.permission.READ_CALL_LOG) && granted(Manifest.permission.WRITE_CALL_LOG)),
        "contactsPermission" to granted(Manifest.permission.READ_CONTACTS),
        "notificationPermission" to (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            granted(Manifest.permission.POST_NOTIFICATIONS)),
        "notificationAccess" to NotificationManagerCompat.getEnabledListenerPackages(activity).contains(activity.packageName),
        "overlayPermission" to Settings.canDrawOverlays(activity),
        "fullScreenIntent" to canUseFullScreenIntent(),
        "sdkInt" to Build.VERSION.SDK_INT,
        "manufacturer" to Build.MANUFACTURER,
    )

    private fun requestDefaultDialer(result: MethodChannel.Result) {
        if (isDefaultDialer(activity)) {
            result.success(true)
            return
        }
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            activity.getSystemService(RoleManager::class.java).createRequestRoleIntent(RoleManager.ROLE_DIALER)
        } else {
            Intent(TelecomManager.ACTION_CHANGE_DEFAULT_DIALER)
                .putExtra(TelecomManager.EXTRA_CHANGE_DEFAULT_DIALER_PACKAGE_NAME, activity.packageName)
        }
        pendingRoleResult?.success(false)
        pendingRoleResult = result
        @Suppress("DEPRECATION")
        activity.startActivityForResult(intent, REQUEST_ROLE)
    }

    private fun requestPermissions(result: MethodChannel.Result) {
        val wanted = mutableListOf(
            Manifest.permission.READ_PHONE_STATE,
            Manifest.permission.CALL_PHONE,
            Manifest.permission.READ_CALL_LOG,
            Manifest.permission.WRITE_CALL_LOG,
            Manifest.permission.READ_CONTACTS,
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) wanted.add(Manifest.permission.POST_NOTIFICATIONS)
        val missing = wanted.filterNot { granted(it) }
        if (missing.isEmpty()) {
            result.success(setupStatus())
            return
        }
        pendingPermissionResult?.success(setupStatus())
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(activity, missing.toTypedArray(), REQUEST_PERMISSIONS)
    }

    private fun notificationAccessIntent(): Intent =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(
                Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                ComponentName(activity, WhatsAppListenerService::class.java).flattenToString(),
            )
        } else {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        }

    private fun fullScreenIntentSettings(): Intent =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:${activity.packageName}"))
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${activity.packageName}"))
        }

    private fun canUseFullScreenIntent(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            activity.getSystemService(NotificationManager::class.java)?.canUseFullScreenIntent() == true
        } else {
            true
        }

    private fun granted(permission: String): Boolean =
        ContextCompat.checkSelfPermission(activity, permission) == PackageManager.PERMISSION_GRANTED

    // Opens a settings page; falls back to the general list if the exact page does not exist on this phone.
    // Opens the phone's text-to-speech settings; with no speech engine at all, the Play Store page of Google's engine.
    private fun openSpeechSetup(result: MethodChannel.Result) {
        val hasEngine = activity.packageManager
            .queryIntentServices(Intent(TextToSpeech.Engine.INTENT_ACTION_TTS_SERVICE), 0).isNotEmpty()
        val choices = if (hasEngine) {
            listOf(Intent("com.android.settings.TTS_SETTINGS"))
        } else {
            listOf(
                Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$GOOGLE_TTS")),
                Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$GOOGLE_TTS")),
            )
        }
        for (intent in choices) {
            try {
                activity.startActivity(intent)
                result.success(null)
                return
            } catch (e: Exception) {
                // Try the next way.
            }
        }
        open(result, Intent(Settings.ACTION_SETTINGS))
    }

    private fun open(result: MethodChannel.Result, intent: Intent) {
        try {
            activity.startActivity(intent)
        } catch (e: Exception) {
            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${activity.packageName}"))
            try {
                activity.startActivity(fallback)
            } catch (ignored: Exception) {
                // Nothing else we can open.
            }
        }
        result.success(null)
    }
}
