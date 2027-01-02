package com.adilhanney.saber

import android.Manifest
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.Intent.FLAG_ACTIVITY_NEW_TASK
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.KeyEvent
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity: FlutterActivity() {
    companion object {
        private const val NATIVE_SHARE_CHANNEL = "com.starcksplay.evoru/native_share"
        private const val UPDATER_CHANNEL = "com.starcksplay.evoru/updater"
        private const val STYLUS_BUTTON_CHANNEL = "com.starcksplay.evoru/stylus_button"
        private const val REQ_POST_NOTIFICATIONS = 41003
    }

    @Volatile
    private var pendingOpenUpdateDialog: Boolean = false
    @Volatile
    private var stylusButtonInterceptorActive: Boolean = false
    private var updaterMethodChannel: MethodChannel? = null
    private var stylusButtonMethodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            NATIVE_SHARE_CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method == "shareFile") {
                val filePath = call.argument<String>("filePath")
                val mimeType = call.argument<String>("mimeType") ?: "*/*"
                if (filePath.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "filePath is required", null)
                    return@setMethodCallHandler
                }
                try {
                    val file = File(filePath)
                    val uri = FileProvider.getUriForFile(
                        this,
                        "${applicationContext.packageName}.fileprovider",
                        file
                    )
                    val sendIntent = Intent(Intent.ACTION_SEND).apply {
                        type = mimeType
                        putExtra(Intent.EXTRA_STREAM, uri)
                        clipData = ClipData.newRawUri("", uri)
                        addFlags(
                            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                Intent.FLAG_ACTIVITY_NEW_TASK
                        )
                    }
                    val chooser = Intent.createChooser(sendIntent, null).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(chooser)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SHARE_FAILED", e.message, null)
                }
            } else if (call.method == "shareFiles") {
                val filePaths = call.argument<List<String>>("filePaths")
                val mimeType = call.argument<String>("mimeType") ?: "*/*"
                if (filePaths.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "filePaths is required", null)
                    return@setMethodCallHandler
                }
                try {
                    val uris = ArrayList<Uri>(filePaths.size)
                    for (path in filePaths) {
                        val uri = FileProvider.getUriForFile(
                            this,
                            "${applicationContext.packageName}.fileprovider",
                            File(path)
                        )
                        uris.add(uri)
                    }
                    val clip = ClipData.newRawUri("", uris[0])
                    for (i in 1 until uris.size) {
                        clip.addItem(ClipData.Item(uris[i]))
                    }
                    val sendIntent = Intent(Intent.ACTION_SEND_MULTIPLE).apply {
                        type = mimeType
                        putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
                        clipData = clip
                        addFlags(
                            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                Intent.FLAG_ACTIVITY_NEW_TASK
                        )
                    }
                    val chooser = Intent.createChooser(sendIntent, null).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(chooser)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SHARE_FAILED", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }

        updaterMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            UPDATER_CHANNEL
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "canRequestPackageInstalls" -> {
                        val canInstall = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            packageManager.canRequestPackageInstalls()
                        } else {
                            true
                        }
                        result.success(canInstall)
                    }
                    "openInstallPermissionSettings" -> {
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                val intent = Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName")
                                ).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("OPEN_SETTINGS_FAILED", e.message, null)
                        }
                    }
                    "installApk" -> {
                        val filePath = call.argument<String>("filePath")
                        if (filePath.isNullOrEmpty()) {
                            result.error("INVALID_ARGS", "filePath is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val file = File(filePath)
                            val uri = FileProvider.getUriForFile(
                                this,
                                "${applicationContext.packageName}.evoru.updater.fileprovider",
                                file
                            )
                            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/vnd.android.package-archive")
                                addFlags(
                                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                        Intent.FLAG_ACTIVITY_NEW_TASK
                                )
                            }
                            startActivity(installIntent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("INSTALL_FAILED", e.message, null)
                        }
                    }
                    "configureUpdateNotifier" -> {
                        try {
                            val isBetaBuild = call.argument<Boolean>("isBetaBuild") ?: false
                            val receiveBetaUpdates = call.argument<Boolean>("receiveBetaUpdates") ?: false
                            val enabled = call.argument<Boolean>("enabled") ?: true

                            val prefs = applicationContext.getSharedPreferences(
                                EvoruUpdateWorker.PREFS_NAME,
                                Context.MODE_PRIVATE
                            )
                            prefs.edit()
                                .putBoolean(EvoruUpdateWorker.KEY_IS_BETA_BUILD, isBetaBuild)
                                .putBoolean(EvoruUpdateWorker.KEY_RECEIVE_BETA_UPDATES, receiveBetaUpdates)
                                .putBoolean(EvoruUpdateWorker.KEY_NOTIFICATIONS_ENABLED, enabled)
                                .apply()

                            EvoruUpdateWorker.ensureChannel(applicationContext)

                            if (enabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                val alreadyGranted = ContextCompat.checkSelfPermission(
                                    this,
                                    Manifest.permission.POST_NOTIFICATIONS
                                ) == PackageManager.PERMISSION_GRANTED
                                val alreadyAsked = prefs.getBoolean(
                                    EvoruUpdateWorker.KEY_ASKED_NOTIF_PERMISSION,
                                    false
                                )
                                if (!alreadyGranted && !alreadyAsked) {
                                    prefs.edit()
                                        .putBoolean(EvoruUpdateWorker.KEY_ASKED_NOTIF_PERMISSION, true)
                                        .apply()
                                    ActivityCompat.requestPermissions(
                                        this,
                                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                        REQ_POST_NOTIFICATIONS
                                    )
                                }
                            }

                            EvoruUpdateWorker.scheduleOrCancel(applicationContext, enabled)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("CONFIGURE_NOTIFIER_FAILED", e.message, null)
                        }
                    }
                    "getPendingUpdateAction" -> {
                        val pending = pendingOpenUpdateDialog
                        pendingOpenUpdateDialog = false
                        result.success(pending)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        stylusButtonMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            STYLUS_BUTTON_CHANNEL
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "setActive" -> {
                        stylusButtonInterceptorActive = call.argument<Boolean>("active") ?: false
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (stylusButtonInterceptorActive && event.keyCode in 600..604) {
            val actionStr = when (event.action) {
                KeyEvent.ACTION_DOWN -> "down"
                KeyEvent.ACTION_UP -> "up"
                else -> null
            }
            if (actionStr != null) {
                val payload = mapOf(
                    "keyCode" to event.keyCode,
                    "action" to actionStr,
                    "repeatCount" to event.repeatCount,
                    "eventTime" to event.eventTime
                )
                stylusButtonMethodChannel?.invokeMethod("onStylusKeyEvent", payload)
                return true
            }
        }
        return super.dispatchKeyEvent(event)
    }

    private fun captureUpdateNotificationIntent(intent: Intent?) {
        if (intent?.getBooleanExtra(EvoruUpdateWorker.EXTRA_OPEN_UPDATE_DIALOG, false) == true) {
            pendingOpenUpdateDialog = true
            intent.removeExtra(EvoruUpdateWorker.EXTRA_OPEN_UPDATE_DIALOG)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureUpdateNotificationIntent(intent)
        val channel = updaterMethodChannel
        if (pendingOpenUpdateDialog && channel != null) {
            pendingOpenUpdateDialog = false
            channel.invokeMethod("onOpenUpdateFromNotification", null)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        if (intent.getIntExtra("org.chromium.chrome.extra.TASK_ID", -1) == this.taskId) {
            this.finish()
            intent.addFlags(FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            super.onCreate(savedInstanceState)
            return
        }
        captureUpdateNotificationIntent(intent)
        super.onCreate(savedInstanceState)

        WindowCompat.setDecorFitsSystemWindows(window, false)

        val windowInsetsController = WindowCompat.getInsetsController(window, window.decorView)
        windowInsetsController.isAppearanceLightNavigationBars = true
    }
}
