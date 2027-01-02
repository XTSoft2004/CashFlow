package com.xtsoft.cashflow

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ClipData
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.MediaStore
import android.provider.Settings
import android.speech.RecognizerIntent
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    private val methodChannelName = "com.xtsoft.cashflow/notifications"
    private val eventChannelName = "com.xtsoft.cashflow/notification_stream"
    private val mainHandler = Handler(Looper.getMainLooper())
    private var notificationChannel: MethodChannel? = null
    private var pendingTappedEntryId: String? = null
    private var pendingWidgetAction: String? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingPermissionRequestCode: Int = 0
    private var pendingVoiceResult: MethodChannel.Result? = null
    private var pendingSaveCsvResult: MethodChannel.Result? = null
    private var pendingSaveCsvContent: String? = null
    private var pendingPickCsvResult: MethodChannel.Result? = null
    private var pendingSaveJsonResult: MethodChannel.Result? = null
    private var pendingSaveJsonContent: String? = null
    private var pendingPickJsonResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        captureTappedEntryId(intent)
        captureWidgetAction(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureTappedEntryId(intent)
        captureWidgetAction(intent)
    }

    private fun captureTappedEntryId(intent: Intent?) {
        val tappedId = intent?.getStringExtra("entryId")?.trim()?.takeIf { it.isNotEmpty() } ?: return
        val ch = notificationChannel
        if (ch != null) {
            pendingTappedEntryId = null
            mainHandler.post {
                ch.invokeMethod("onTransactionNotificationTapped", tappedId)
            }
        } else {
            pendingTappedEntryId = tappedId
        }
    }

    private fun captureWidgetAction(intent: Intent?) {
        val action = intent?.getStringExtra("widgetAction")?.trim()?.takeIf { it.isNotEmpty() } ?: return
        val ch = notificationChannel
        if (ch != null) {
            pendingWidgetAction = null
            mainHandler.post {
                ch.invokeMethod("onWidgetAction", action)
            }
        } else {
            pendingWidgetAction = action
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, methodChannelName)
        notificationChannel = channel
        channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "isPermissionGranted" -> result.success(isNotificationAccessGranted())
                    "openNotificationSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "pendingNotificationPage" -> {
                        val afterTime = call.argument<Number>("afterTime")?.toLong()
                        val afterId = call.argument<String>("afterId")
                        val limit = call.argument<Int>("limit") ?: 64
                        withNotificationQueue(result) {
                            BankNotificationListenerService.pendingPage(applicationContext, afterTime, afterId, limit)
                        }
                    }
                    "isNotificationListenerConnected" ->
                        result.success(BankNotificationListenerService.listenerConnected)
                    "notificationCaptureConfig" -> result.success(mapOf(
                        "enabled" to BankNotificationListenerService.captureEnabled(applicationContext),
                        "packages" to BankNotificationListenerService.linkedPackages(applicationContext),
                    ))
                    "setNotificationCaptureConfig" -> {
                        BankNotificationListenerService.saveConfiguration(
                            applicationContext,
                            call.argument<Boolean>("enabled") ?: false,
                            call.argument<String>("packages") ?: "{}",
                            call.argument<List<String>>("knownPackages")?.toSet().orEmpty(),
                        )
                        result.success(null)
                    }
                    "acknowledgeNotifications" -> {
                        val ids = call.argument<List<String>>("ids").orEmpty()
                        withNotificationQueue(result) {
                            BankNotificationListenerService.acknowledge(applicationContext, ids)
                            null
                        }
                    }
                    "launchVietQrPayment" -> {
                        val deepLink = call.argument<String>("deepLink")
                        val scheme = call.argument<String>("scheme")
                        val pkg = call.argument<String>("packageName")
                        val directTransferUrl = call.argument<String>("directTransferUrl")
                        val qrPngBytes = call.argument<ByteArray>("qrPngBytes")
                        val supportsImageShare = call.argument<Boolean>("supportsImageShare") ?: false
                        result.success(
                            launchExternalPayment(
                                deepLink,
                                scheme,
                                pkg,
                                directTransferUrl,
                                qrPngBytes,
                                supportsImageShare,
                            ),
                        )
                    }
                    "saveQrToGallery" -> {
                        val qrPngBytes = call.argument<ByteArray>("qrPngBytes")
                        result.success(saveQrPngToGallery(qrPngBytes))
                    }
                    "requestPostNotificationPermission" -> {
                        requestPostNotificationPermissionIfNeeded(result)
                    }
                    "isPostNotificationGranted" -> {
                        result.success(isPostNotificationGranted())
                    }
                    "isCameraPermissionGranted" -> {
                        result.success(isCameraPermissionGranted())
                    }
                    "requestCameraPermission" -> {
                        requestCameraPermissionIfNeeded(result)
                    }
                    "openAppSettings" -> {
                        val intent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", packageName, null),
                        ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                        startActivity(intent)
                        result.success(true)
                    }
                    "showLocalNotification" -> {
                        val title = call.argument<String>("title") ?: "CashFlow"
                        val body = call.argument<String>("body") ?: ""
                        val entryId = call.argument<String>("entryId")
                        result.success(showTransactionNotification(title, body, entryId))
                    }
                    "scheduleDebtReminders" -> {
                        DebtReminders.replaceAll(
                            applicationContext,
                            call.arguments<List<Map<String, Any?>>>().orEmpty(),
                        )
                        result.success(true)
                    }
                    "consumeTappedTransactionId" -> {
                        val id = pendingTappedEntryId
                        pendingTappedEntryId = null
                        result.success(id)
                    }
                    "consumeWidgetAction" -> {
                        val action = pendingWidgetAction
                        pendingWidgetAction = null
                        result.success(action)
                    }
                    "updateHomeWidgets" -> {
                        @Suppress("UNCHECKED_CAST")
                        val payload = call.arguments as? Map<String, Any?> ?: emptyMap()
                        CashFlowWidgetUpdater.saveAndRefresh(applicationContext, payload)
                        result.success(true)
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        val ignoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            pm.isIgnoringBatteryOptimizations(packageName)
                        } else {
                            true
                        }
                        result.success(ignoring)
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        val launched = runCatching {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                val intent = Intent(
                                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                    Uri.parse("package:$packageName"),
                                ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                                startActivity(intent)
                                true
                            } else {
                                true
                            }
                        }.getOrElse {
                            runCatching {
                                startActivity(
                                    Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                    },
                                )
                                true
                            }.getOrDefault(false)
                        }
                        result.success(launched)
                    }
                    "getDeviceBrand" -> {
                        result.success(Build.MANUFACTURER.orEmpty().lowercase())
                    }
                    "startVoiceInput" -> {
                        startVoiceInput(result)
                    }
                    "saveCsvFile" -> {
                        val fileName = call.argument<String>("fileName") ?: "CashFlow-backup.csv"
                        val content = call.argument<String>("content") ?: ""
                        saveCsvFile(fileName, content, result)
                    }
                    "pickCsvFile" -> {
                        pickCsvFile(result)
                    }
                    "getAppInfo" -> {
                        result.success(getAppInfoMap())
                    }
                    "canInstallPackages" -> {
                        val canInstall = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            packageManager.canRequestPackageInstalls()
                        } else {
                            true
                        }
                        result.success(canInstall)
                    }
                    "openInstallPackagesSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName"),
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                        }
                        result.success(true)
                    }
                    "installApk" -> {
                        val filePath = call.argument<String>("filePath")
                        result.success(installApkFile(filePath))
                    }
                    "saveBackupToDownloads" -> {
                        val fileName = call.argument<String>("fileName") ?: "cashflow_backup.json"
                        val content = call.argument<String>("content") ?: ""
                        result.success(saveBackupToDownloads(fileName, content))
                    }
                    "exportBackupJson" -> {
                        val fileName = call.argument<String>("fileName") ?: "cashflow_backup.json"
                        val content = call.argument<String>("content") ?: ""
                        exportBackupJson(fileName, content, result)
                    }
                    "pickBackupJson" -> {
                        pickBackupJson(result)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, eventChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    BankNotificationListenerService.onNotificationReceived = { payload ->
                        mainHandler.post {
                            events?.success(payload)
                        }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    BankNotificationListenerService.onNotificationReceived = null
                }
            })
    }

    private fun <T> withNotificationQueue(result: MethodChannel.Result, operation: () -> T) {
        BankNotificationListenerService.onQueueThread(operation) { outcome ->
            mainHandler.post {
                outcome.fold(
                    onSuccess = { result.success(it) },
                    onFailure = { result.error("QUEUE_IO", "Notification queue unavailable", null) },
                )
            }
        }
    }

    private fun launchExternalPayment(
        deepLink: String?,
        scheme: String?,
        pkg: String?,
        directTransferUrl: String?,
        qrPngBytes: ByteArray?,
        supportsImageShare: Boolean,
    ): Boolean {
        if (supportsImageShare && qrPngBytes != null && qrPngBytes.isNotEmpty() && !pkg.isNullOrBlank()) {
            try {
                val mediaUri = insertQrIntoMediaStore(qrPngBytes)
                val shareUri = mediaUri ?: run {
                    val shareDir = File(cacheDir, "share").apply { mkdirs() }
                    val qrFile = File(shareDir, "vietqr_pay.png")
                    qrFile.writeBytes(qrPngBytes)
                    FileProvider.getUriForFile(
                        this,
                        "$packageName.fileprovider",
                        qrFile,
                    )
                }
                val mimeType = if (mediaUri != null) "image/jpeg" else "image/png"
                grantUriPermission(pkg, shareUri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                val shareIntent = Intent(Intent.ACTION_SEND).apply {
                    type = mimeType
                    putExtra(Intent.EXTRA_STREAM, shareUri)
                    clipData = ClipData.newRawUri("vietqr", shareUri)
                    setPackage(pkg)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(shareIntent)
                return true
            } catch (_: Exception) {
            }
        }
        if (!directTransferUrl.isNullOrBlank() && !pkg.isNullOrBlank()) {
            try {
                val direct = Intent(Intent.ACTION_VIEW, Uri.parse(directTransferUrl)).apply {
                    setPackage(pkg)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(direct)
                return true
            } catch (_: Exception) {
            }
        }
        if (!scheme.isNullOrBlank() && !pkg.isNullOrBlank()) {
            try {
                val byScheme = Intent(Intent.ACTION_VIEW, Uri.parse(scheme)).apply {
                    setPackage(pkg)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(byScheme)
                return true
            } catch (_: Exception) {
            }
        }
        if (!pkg.isNullOrBlank()) {
            try {
                val launchIntent = packageManager.getLaunchIntentForPackage(pkg)?.apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                if (launchIntent != null) {
                    startActivity(launchIntent)
                    return true
                }
            } catch (_: Exception) {
            }
        }
        if (!deepLink.isNullOrBlank()) {
            val browserPkg = packageManager.resolveActivity(
                Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com")),
                0,
            )?.activityInfo?.packageName
            if (!browserPkg.isNullOrBlank()) {
                try {
                    val viaBrowser = Intent(Intent.ACTION_VIEW, Uri.parse(deepLink)).apply {
                        setPackage(browserPkg)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(viaBrowser)
                    return true
                } catch (_: Exception) {
                }
            }
            try {
                val universal = Intent(Intent.ACTION_VIEW, Uri.parse(deepLink)).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(universal)
                return true
            } catch (_: Exception) {
            }
        }
        return false
    }

    private fun insertQrIntoMediaStore(qrPngBytes: ByteArray): Uri? {
        return try {
            val bitmap = BitmapFactory.decodeByteArray(qrPngBytes, 0, qrPngBytes.size) ?: return null
            val filename = "vietqr_${System.currentTimeMillis()}.jpg"
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, filename)
                put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/CashFlow")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
            }
            val resolver = contentResolver
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: return null
            resolver.openOutputStream(uri)?.use { out ->
                bitmap.compress(android.graphics.Bitmap.CompressFormat.JPEG, 100, out)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            }
            uri
        } catch (_: Exception) {
            null
        }
    }

    private fun saveQrPngToGallery(qrPngBytes: ByteArray?): Boolean {
        if (qrPngBytes == null || qrPngBytes.isEmpty()) return false
        return try {
            val filename = "CashFlow_VietQR_${System.currentTimeMillis()}.png"
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, filename)
                put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/CashFlow")
                }
            }
            val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: return false
            contentResolver.openOutputStream(uri)?.use { out ->
                out.write(qrPngBytes)
            } ?: return false
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun isPostNotificationGranted(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return NotificationManagerCompat.from(this).areNotificationsEnabled()
        }
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun isCameraPermissionGranted(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.CAMERA,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestCameraPermissionIfNeeded(result: MethodChannel.Result) {
        if (isCameraPermissionGranted()) {
            result.success(true)
            return
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result
        pendingPermissionRequestCode = 1010
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.CAMERA),
            1010,
        )
    }

    private fun requestPostNotificationPermissionIfNeeded(result: MethodChannel.Result) {
        val granted = isPostNotificationGranted()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || granted) {
            result.success(granted)
            return
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result
        pendingPermissionRequestCode = 1009
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            1009,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == pendingPermissionRequestCode && pendingPermissionResult != null) {
            val granted =
                grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
            pendingPermissionRequestCode = 0
        }
    }

    private fun startVoiceInput(result: MethodChannel.Result) {
        pendingVoiceResult?.success(null)
        pendingVoiceResult = result
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "vi-VN")
            putExtra(RecognizerIntent.EXTRA_PROMPT, "Nói giao dịch (vd: Ăn trưa 45k tiền mặt)")
        }
        val launched = runCatching {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, 9402)
            true
        }.getOrDefault(false)
        if (!launched) {
            pendingVoiceResult = null
            result.error("voice_unavailable", "No speech recognizer", null)
        }
    }

    private fun saveCsvFile(
        fileName: String,
        content: String,
        result: MethodChannel.Result,
    ) {
        pendingSaveCsvResult?.success(false)
        pendingSaveCsvResult = result
        pendingSaveCsvContent = content
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "text/csv"
            putExtra(Intent.EXTRA_TITLE, fileName)
        }
        val launched = runCatching {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, 9403)
            true
        }.getOrDefault(false)
        if (!launched) {
            pendingSaveCsvResult = null
            pendingSaveCsvContent = null
            result.success(false)
        }
    }

    private fun pickCsvFile(result: MethodChannel.Result) {
        pendingPickCsvResult?.success(null)
        pendingPickCsvResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf("text/csv", "text/comma-separated-values", "text/plain", "application/csv"),
            )
        }
        val launched = runCatching {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, 9404)
            true
        }.getOrDefault(false)
        if (!launched) {
            pendingPickCsvResult = null
            result.success(null)
        }
    }

    private fun saveBackupToDownloads(fileName: String, content: String): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        return runCatching {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, "application/json")
                put(
                    MediaStore.MediaColumns.RELATIVE_PATH,
                    "${Environment.DIRECTORY_DOWNLOADS}/CashFlow_Backups",
                )
            }
            val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: return null
            contentResolver.openOutputStream(uri)?.use { out ->
                out.write(content.toByteArray(Charsets.UTF_8))
                out.flush()
            } ?: return null
            "Download/CashFlow_Backups/$fileName"
        }.getOrNull()
    }

    private fun exportBackupJson(
        fileName: String,
        content: String,
        result: MethodChannel.Result,
    ) {
        pendingSaveJsonResult?.success(false)
        pendingSaveJsonResult = result
        pendingSaveJsonContent = content
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/json"
            putExtra(Intent.EXTRA_TITLE, fileName)
        }
        val launched = runCatching {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, 9405)
            true
        }.getOrDefault(false)
        if (!launched) {
            pendingSaveJsonResult = null
            pendingSaveJsonContent = null
            result.success(false)
        }
    }

    private fun pickBackupJson(result: MethodChannel.Result) {
        pendingPickJsonResult?.success(null)
        pendingPickJsonResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf("application/json", "text/json", "text/plain", "application/octet-stream"),
            )
        }
        val launched = runCatching {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, 9406)
            true
        }.getOrDefault(false)
        if (!launched) {
            pendingPickJsonResult = null
            result.success(null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 9402 && pendingVoiceResult != null) {
            val text = if (resultCode == RESULT_OK) {
                data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()?.trim()
            } else {
                null
            }
            pendingVoiceResult?.success(text)
            pendingVoiceResult = null
        } else if (requestCode == 9403 && pendingSaveCsvResult != null) {
            val uri = if (resultCode == RESULT_OK) data?.data else null
            val content = pendingSaveCsvContent
            val callback = pendingSaveCsvResult
            pendingSaveCsvResult = null
            pendingSaveCsvContent = null
            if (uri != null && content != null) {
                val ok = runCatching {
                    contentResolver.openOutputStream(uri)?.use { out ->
                        out.write("\uFEFF$content".toByteArray(Charsets.UTF_8))
                        out.flush()
                    } != null
                }.getOrDefault(false)
                callback?.success(ok)
            } else {
                callback?.success(false)
            }
        } else if (requestCode == 9404 && pendingPickCsvResult != null) {
            val uri = if (resultCode == RESULT_OK) data?.data else null
            val callback = pendingPickCsvResult
            pendingPickCsvResult = null
            if (uri != null) {
                val text = runCatching {
                    contentResolver.openInputStream(uri)
                        ?.bufferedReader(Charsets.UTF_8)
                        ?.use { it.readText() }
                }.getOrNull()
                callback?.success(text)
            } else {
                callback?.success(null)
            }
        } else if (requestCode == 9405 && pendingSaveJsonResult != null) {
            val uri = if (resultCode == RESULT_OK) data?.data else null
            val content = pendingSaveJsonContent
            val callback = pendingSaveJsonResult
            pendingSaveJsonResult = null
            pendingSaveJsonContent = null
            if (uri != null && content != null) {
                val ok = runCatching {
                    contentResolver.openOutputStream(uri)?.use { out ->
                        out.write(content.toByteArray(Charsets.UTF_8))
                        out.flush()
                    } != null
                }.getOrDefault(false)
                callback?.success(ok)
            } else {
                callback?.success(false)
            }
        } else if (requestCode == 9406 && pendingPickJsonResult != null) {
            val uri = if (resultCode == RESULT_OK) data?.data else null
            val callback = pendingPickJsonResult
            pendingPickJsonResult = null
            if (uri != null) {
                val text = runCatching {
                    contentResolver.openInputStream(uri)
                        ?.bufferedReader(Charsets.UTF_8)
                        ?.use { it.readText() }
                }.getOrNull()
                callback?.success(text)
            } else {
                callback?.success(null)
            }
        }
    }

    private fun showTransactionNotification(
        title: String,
        body: String,
        entryId: String?,
    ): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) return false
        }

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "cashflow_transactions"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "Biến động thu chi CashFlow",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Thông báo khi CashFlow phát hiện giao dịch mới từ ngân hàng hoặc Gmail"
            }
            manager.createNotificationChannel(channel)
        }

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (!entryId.isNullOrBlank()) {
                putExtra("entryId", entryId)
            }
        }
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val requestCode = entryId?.hashCode() ?: 0
        val pendingIntent = PendingIntent.getActivity(this, requestCode, launchIntent, pendingFlags)
        val largeIcon = BitmapFactory.decodeResource(resources, R.mipmap.ic_launcher)

        val notification = NotificationCompat.Builder(this, channelId)
            .setSmallIcon(R.drawable.ic_notification)
            .setLargeIcon(largeIcon)
            .setColor(0xFF1E2357.toInt())
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(pendingIntent)
            .build()

        val id = (System.currentTimeMillis() and 0x7FFFFFFF).toInt()
        manager.notify(id, notification)
        return true
    }

    private fun isNotificationAccessGranted(): Boolean {
        val flat = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners",
        ) ?: return false
        val listener = ComponentName(this, BankNotificationListenerService::class.java)
        return flat.split(":").any { ComponentName.unflattenFromString(it) == listener }
    }

    private fun getAppInfoMap(): Map<String, Any> {
        val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(packageName, 0)
        }
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            pkgInfo.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            pkgInfo.versionCode.toLong()
        }
        return mapOf(
            "versionName" to (pkgInfo.versionName ?: "1.0.0"),
            "versionCode" to versionCode,
            "packageName" to packageName,
            "filesDir" to filesDir.absolutePath,
            "cacheDir" to cacheDir.absolutePath,
        )
    }

    private fun installApkFile(filePath: String?): Boolean {
        if (filePath.isNullOrBlank()) return false
        val apkFile = File(filePath)
        if (!apkFile.exists() || !apkFile.isFile) return false
        return try {
            val contentUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                apkFile,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
