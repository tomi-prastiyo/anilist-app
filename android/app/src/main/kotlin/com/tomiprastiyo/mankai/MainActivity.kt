package com.tomiprastiyo.mankai

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import android.webkit.MimeTypeMap
import androidx.core.app.ActivityCompat
import com.tomiprastiyo.mankai.notifications.MankaiNotificationManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val WRAPPED_CHANNEL = "com.tomiprastiyo.mankai/wrapped_export"
        private const val THEME_AUDIO_CHANNEL = "com.tomiprastiyo.mankai/theme_audio"
        private const val PROFILE_MEDIA_CHANNEL = "com.tomiprastiyo.mankai/profile_media"
        private const val NOTIFICATIONS_CHANNEL = "com.tomiprastiyo.mankai/notifications"
        private const val AUTH_CALLBACK_CHANNEL = "com.tomiprastiyo.mankai/auth_callback"
        private const val APP_INFO_CHANNEL = "com.tomiprastiyo.mankai/app_info"
        private const val BACKUP_CHANNEL = "com.tomiprastiyo.mankai/backup"
        private const val REQUEST_PICK_IMAGE = 4102
        private const val REQUEST_NOTIF_PERMISSION = 4103
        private const val REQUEST_CREATE_BACKUP = 4104
        private const val REQUEST_OPEN_BACKUP = 4105
        private const val MAX_BACKUP_BYTES = 2 * 1024 * 1024
    }

    private var audioChannel: MethodChannel? = null
    private var notificationsChannel: MethodChannel? = null
    private var authCallbackChannel: MethodChannel? = null
    private var pendingImagePickResult: MethodChannel.Result? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingBackupSaveResult: MethodChannel.Result? = null
    private var pendingBackupSaveJson: String? = null
    private var pendingBackupOpenResult: MethodChannel.Result? = null
    private var pendingNotificationRoute: String? = null
    private var pendingAuthCallbackUri: String? = null
    private var themePlayer: MediaPlayer? = null
    private var currentTrackId: String? = null
    private var pendingUrls: List<String> = emptyList()
    private var pendingUrlIndex: Int = 0
    private val mainHandler = Handler(Looper.getMainLooper())
    private var fadeRunnable: Runnable? = null
    private var currentFadeInMs: Int = 0
    private var currentTargetVolume: Float = 1.0f

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WRAPPED_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "savePng" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName") ?: "mankai_wrapped.png"
                        if (bytes == null) {
                            result.error("INVALID_ARGS", "Missing PNG bytes", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            try {
                                val saved = insertPngToGallery(bytes, fileName)
                                runOnUiThread { result.success(saved.second) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("SAVE_FAILED", e.message ?: "Failed to save PNG", null)
                                }
                            }
                        }.start()
                    }
                    "sharePng" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName") ?: "mankai_wrapped.png"
                        val caption = call.argument<String>("caption") ?: "My Mankai AniList Wrapped"
                        if (bytes == null) {
                            result.error("INVALID_ARGS", "Missing PNG bytes", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            try {
                                val saved = insertPngToGallery(bytes, fileName)
                                val uri = saved.first
                                runOnUiThread {
                                    val shareIntent = Intent(Intent.ACTION_SEND).apply {
                                        type = "image/png"
                                        putExtra(Intent.EXTRA_STREAM, uri)
                                        putExtra(Intent.EXTRA_TEXT, caption)
                                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    }
                                    startActivity(Intent.createChooser(shareIntent, "Share Mankai Wrapped"))
                                    result.success(true)
                                }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("SHARE_FAILED", e.message ?: "Failed to share PNG", null)
                                }
                            }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            }

        audioChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, THEME_AUDIO_CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        val trackId = call.argument<String>("trackId")
                        val urls = call.argument<List<String>>("urls")
                        val fadeInMs = (call.argument<Number>("fadeInMs")?.toInt() ?: 0).coerceAtLeast(0)
                        val volume = (call.argument<Number>("volume")?.toFloat() ?: 1.0f).coerceIn(0f, 1f)
                        if (trackId.isNullOrBlank() || urls.isNullOrEmpty()) {
                            result.error("INVALID_ARGS", "Missing trackId or URLs", null)
                            return@setMethodCallHandler
                        }
                        playThemeUrls(trackId, urls, fadeInMs, volume)
                        result.success(true)
                    }
                    "pause" -> {
                        cancelFade()
                        try {
                            if (themePlayer?.isPlaying == true) {
                                themePlayer?.pause()
                                notifyAudioState(currentTrackId, "paused")
                            }
                        } catch (_: Exception) {}
                        result.success(true)
                    }
                    "resume" -> {
                        val fadeInMs = (call.argument<Number>("fadeInMs")?.toInt() ?: 0).coerceAtLeast(0)
                        try {
                            val mp = themePlayer
                            if (mp != null && !mp.isPlaying) {
                                cancelFade()
                                if (fadeInMs > 0) {
                                    mp.setVolume(0f, 0f)
                                    mp.start()
                                    startFadeIn(mp, fadeInMs, currentTargetVolume)
                                } else {
                                    mp.setVolume(currentTargetVolume, currentTargetVolume)
                                    mp.start()
                                }
                                notifyAudioState(currentTrackId, "playing")
                            }
                        } catch (_: Exception) {
                            releaseThemePlayer()
                            notifyAudioState(currentTrackId, "error")
                        }
                        result.success(true)
                    }
                    "stop" -> {
                        val prevId = currentTrackId
                        releaseThemePlayer()
                        notifyAudioState(prevId, "stopped")
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PROFILE_MEDIA_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickImage" -> {
                        pendingImagePickResult?.success(null)
                        pendingImagePickResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "image/*"
                            putExtra(
                                Intent.EXTRA_MIME_TYPES,
                                arrayOf("image/jpeg", "image/png", "image/gif", "image/webp")
                            )
                        }
                        try {
                            startActivityForResult(intent, REQUEST_PICK_IMAGE)
                        } catch (_: ActivityNotFoundException) {
                            pendingImagePickResult = null
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        pendingNotificationRoute = intent?.getStringExtra(MankaiNotificationManager.EXTRA_ROUTE)
        notificationsChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIFICATIONS_CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermission" -> {
                        result.success(MankaiNotificationManager.hasNotificationPermission(this))
                    }
                    "requestPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                            MankaiNotificationManager.hasNotificationPermission(this)
                        ) {
                            MankaiNotificationManager.ensureChannels(this)
                            result.success(true)
                        } else {
                            pendingPermissionResult?.success(false)
                            pendingPermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQUEST_NOTIF_PERMISSION
                            )
                        }
                    }
                    "openSystemSettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                }
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.fromParts("package", packageName, null)
                                }
                            }
                            startActivity(intent)
                        } catch (_: Exception) {
                            try {
                                val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.fromParts("package", packageName, null)
                                }
                                startActivity(fallback)
                            } catch (_: Exception) {}
                        }
                        result.success(true)
                    }
                    "showTestNotification" -> {
                        if (!MankaiNotificationManager.hasNotificationPermission(this)) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val title = call.argument<String>("title") ?: "Mankai Notifications Active"
                        val body = call.argument<String>("body")
                            ?: "Episode reminders and AniList alerts are ready."
                        MankaiNotificationManager.showNotification(
                            context = this,
                            notifId = 888001,
                            channelId = MankaiNotificationManager.CHANNEL_ANILIST,
                            title = title,
                            body = body,
                            routePayload = "notifications"
                        )
                        result.success(true)
                    }
                    "syncConfig" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val airingEnabled = call.argument<Boolean>("airingEnabled") ?: true
                        val inboxEnabled = call.argument<Boolean>("inboxEnabled") ?: true
                        val intervalMinutes = (call.argument<Number>("intervalMinutes")?.toInt() ?: 30)
                        val accessToken = call.argument<String>("accessToken")
                        val allowReplies = call.argument<Boolean>("allowReplies") ?: true
                        val allowSocial = call.argument<Boolean>("allowSocial") ?: true
                        val allowAiring = call.argument<Boolean>("allowAiring") ?: false
                        val titleLanguage = call.argument<String>("titleLanguage") ?: "ROMAJI"
                        val baselineLatestId = (call.argument<Number>("baselineLatestId")?.toInt() ?: 0)
                        MankaiNotificationManager.syncConfig(
                            context = this,
                            enabled = enabled,
                            airingEnabled = airingEnabled,
                            inboxEnabled = inboxEnabled,
                            intervalMinutes = intervalMinutes,
                            accessToken = accessToken,
                            allowReplies = allowReplies,
                            allowSocial = allowSocial,
                            allowAiring = allowAiring,
                            titleLanguage = titleLanguage,
                            baselineLatestId = baselineLatestId
                        )
                        result.success(true)
                    }
                    "scheduleAiringReminders" -> {
                        val alarmsJson = call.argument<String>("alarmsJson") ?: "[]"
                        MankaiNotificationManager.scheduleAiringAlarms(this, alarmsJson)
                        result.success(true)
                    }
                    "cancelAll" -> {
                        MankaiNotificationManager.cancelAll(this)
                        result.success(true)
                    }
                    "getInitialRoute" -> {
                        val route = pendingNotificationRoute
                        pendingNotificationRoute = null
                        result.success(route)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        val initialAuthUri = extractAniListAuthCallbackUri(intent)
        if (!initialAuthUri.isNullOrBlank()) {
            pendingAuthCallbackUri = initialAuthUri
            intent?.data = null
        }
        authCallbackChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUTH_CALLBACK_CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialCallbackUri" -> {
                        val uri = pendingAuthCallbackUri
                        pendingAuthCallbackUri = null
                        result.success(uri)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, APP_INFO_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppVersion" -> {
                        val version = try {
                            val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                packageManager.getPackageInfo(
                                    packageName,
                                    PackageManager.PackageInfoFlags.of(0)
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getPackageInfo(packageName, 0)
                            }
                            pkgInfo.versionName ?: ""
                        } catch (_: Exception) {
                            ""
                        }
                        result.success(version)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BACKUP_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveBackupFile" -> {
                        val fileName = call.argument<String>("fileName") ?: "mankai-backup.json"
                        val jsonContent = call.argument<String>("jsonContent")
                        if (jsonContent.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "Backup JSON content is empty.", null)
                            return@setMethodCallHandler
                        }
                        pendingBackupSaveResult?.success(false)
                        pendingBackupSaveResult = result
                        pendingBackupSaveJson = jsonContent
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, fileName)
                        }
                        try {
                            startActivityForResult(intent, REQUEST_CREATE_BACKUP)
                        } catch (_: ActivityNotFoundException) {
                            pendingBackupSaveResult = null
                            pendingBackupSaveJson = null
                            result.error("NO_FILE_PICKER", "No document creator available on this device.", null)
                        }
                    }
                    "pickBackupFile" -> {
                        pendingBackupOpenResult?.success(null)
                        pendingBackupOpenResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            putExtra(
                                Intent.EXTRA_MIME_TYPES,
                                arrayOf("application/json", "text/plain", "application/octet-stream")
                            )
                        }
                        try {
                            startActivityForResult(intent, REQUEST_OPEN_BACKUP)
                        } catch (_: ActivityNotFoundException) {
                            pendingBackupOpenResult = null
                            result.error("NO_FILE_PICKER", "No file picker available on this device.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun playThemeUrls(trackId: String, urls: List<String>, fadeInMs: Int = 0, volume: Float = 1.0f) {
        releaseThemePlayer()
        currentTrackId = trackId
        pendingUrls = urls
        pendingUrlIndex = 0
        currentFadeInMs = fadeInMs
        currentTargetVolume = volume.coerceIn(0f, 1f)
        notifyAudioState(trackId, "loading")
        startNextUrl()
    }

    private fun startNextUrl() {
        val trackId = currentTrackId ?: return
        if (pendingUrlIndex >= pendingUrls.size) {
            releaseThemePlayer()
            notifyAudioState(trackId, "error")
            return
        }
        val url = pendingUrls[pendingUrlIndex]
        try {
            val player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setDataSource(url)
                setOnPreparedListener { mp ->
                    if (currentTrackId == trackId && themePlayer === mp) {
                        cancelFade()
                        if (currentFadeInMs > 0) {
                            mp.setVolume(0f, 0f)
                            mp.start()
                            startFadeIn(mp, currentFadeInMs, currentTargetVolume)
                        } else {
                            mp.setVolume(currentTargetVolume, currentTargetVolume)
                            mp.start()
                        }
                        notifyAudioState(trackId, "playing")
                    }
                }
                setOnCompletionListener { mp ->
                    if (currentTrackId == trackId && themePlayer === mp) {
                        releaseThemePlayer()
                        notifyAudioState(trackId, "completed")
                    }
                }
                setOnErrorListener { mp, _, _ ->
                    if (currentTrackId == trackId && themePlayer === mp) {
                        cancelFade()
                        try {
                            mp.release()
                        } catch (_: Exception) {}
                        themePlayer = null
                        pendingUrlIndex += 1
                        startNextUrl()
                    }
                    true
                }
                prepareAsync()
            }
            themePlayer = player
        } catch (_: Exception) {
            themePlayer = null
            pendingUrlIndex += 1
            startNextUrl()
        }
    }

    private fun cancelFade() {
        fadeRunnable?.let { mainHandler.removeCallbacks(it) }
        fadeRunnable = null
    }

    private fun startFadeIn(mp: MediaPlayer, durationMs: Int, target: Float) {
        cancelFade()
        if (durationMs <= 0 || target <= 0f) {
            try {
                if (themePlayer === mp) {
                    mp.setVolume(target, target)
                }
            } catch (_: Exception) {}
            return
        }
        val stepMs = 50L
        val totalSteps = (durationMs / stepMs.toInt()).coerceAtLeast(1)
        var step = 0
        val runnable = object : Runnable {
            override fun run() {
                try {
                    if (themePlayer !== mp || !mp.isPlaying) {
                        cancelFade()
                        return
                    }
                    step += 1
                    val fraction = (step.toFloat() / totalSteps.toFloat()).coerceIn(0f, 1f)
                    // Perceptual ease-in curve so volume rises gently from silence
                    val vol = (target * fraction * fraction).coerceIn(0f, target)
                    mp.setVolume(vol, vol)
                    if (step < totalSteps) {
                        mainHandler.postDelayed(this, stepMs)
                    } else {
                        fadeRunnable = null
                    }
                } catch (_: Exception) {
                    cancelFade()
                }
            }
        }
        fadeRunnable = runnable
        mainHandler.postDelayed(runnable, stepMs)
    }

    private fun releaseThemePlayer() {
        cancelFade()
        try {
            themePlayer?.let { mp ->
                if (mp.isPlaying) mp.stop()
                mp.release()
            }
        } catch (_: Exception) {}
        themePlayer = null
        currentTrackId = null
        pendingUrls = emptyList()
        pendingUrlIndex = 0
        currentFadeInMs = 0
        currentTargetVolume = 1.0f
    }

    private fun notifyAudioState(trackId: String?, status: String) {
        runOnUiThread {
            audioChannel?.invokeMethod(
                "onStateChanged",
                mapOf("trackId" to trackId, "status" to status)
            )
        }
    }

    private fun extractAniListAuthCallbackUri(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) return null
        val data = intent.data ?: return null
        val scheme = data.scheme ?: return null
        if (!scheme.equals("mankai", ignoreCase = true) && !scheme.equals("anilistapp", ignoreCase = true)) {
            return null
        }
        val host = data.host ?: ""
        if (host.equals("mal-callback", ignoreCase = true)) {
            return null
        }
        val raw = intent.dataString ?: return null
        val isAniListHost = host.equals("auth", ignoreCase = true) ||
            host.equals("anilist-callback", ignoreCase = true)
        if (isAniListHost || raw.contains("access_token=") || raw.contains("error=")) {
            return raw
        }
        return null
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val authUri = extractAniListAuthCallbackUri(intent)
        if (!authUri.isNullOrBlank()) {
            intent.data = null
            val ch = authCallbackChannel
            if (ch != null) {
                pendingAuthCallbackUri = null
                runOnUiThread { ch.invokeMethod("onAuthCallback", authUri) }
            } else {
                pendingAuthCallbackUri = authUri
            }
        }
        val route = intent.getStringExtra(MankaiNotificationManager.EXTRA_ROUTE)
        if (!route.isNullOrBlank()) {
            val ch = notificationsChannel
            if (ch != null) {
                pendingNotificationRoute = null
                runOnUiThread { ch.invokeMethod("onNotificationTap", route) }
            } else {
                pendingNotificationRoute = route
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_NOTIF_PERMISSION) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) {
                MankaiNotificationManager.ensureChannels(this)
            }
            val cb = pendingPermissionResult
            pendingPermissionResult = null
            cb?.success(granted)
        }
    }

    override fun onDestroy() {
        pendingImagePickResult = null
        pendingPermissionResult = null
        pendingBackupSaveResult = null
        pendingBackupSaveJson = null
        pendingBackupOpenResult = null
        releaseThemePlayer()
        super.onDestroy()
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_PICK_IMAGE) {
            val cb = pendingImagePickResult
            pendingImagePickResult = null
            val sourceUri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (cb == null) return
            if (sourceUri == null) {
                cb.success(null)
                return
            }
            Thread {
                try {
                    val mime = contentResolver.getType(sourceUri)
                    val ext = MimeTypeMap.getSingleton().getExtensionFromMimeType(mime) ?: "jpg"
                    val outFile = File(cacheDir, "anilist_upload_${System.currentTimeMillis()}.$ext")
                    contentResolver.openInputStream(sourceUri)?.use { input ->
                        outFile.outputStream().use { output ->
                            input.copyTo(output)
                        }
                    } ?: throw IllegalStateException("Cannot open selected image stream")
                    val fileUri = Uri.fromFile(outFile).toString()
                    runOnUiThread { cb.success(fileUri) }
                } catch (_: Exception) {
                    runOnUiThread { cb.success(null) }
                }
            }.start()
        } else if (requestCode == REQUEST_CREATE_BACKUP) {
            val cb = pendingBackupSaveResult
            val json = pendingBackupSaveJson
            pendingBackupSaveResult = null
            pendingBackupSaveJson = null
            val targetUri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (cb == null) return
            if (targetUri == null || json == null) {
                cb.success(false)
                return
            }
            Thread {
                try {
                    contentResolver.openOutputStream(targetUri)?.use { output ->
                        output.write(json.toByteArray(Charsets.UTF_8))
                        output.flush()
                    } ?: throw IllegalStateException("Unable to open backup destination stream.")
                    runOnUiThread { cb.success(true) }
                } catch (e: Exception) {
                    runOnUiThread {
                        cb.error("SAVE_FAILED", e.message ?: "Failed to save backup file.", null)
                    }
                }
            }.start()
        } else if (requestCode == REQUEST_OPEN_BACKUP) {
            val cb = pendingBackupOpenResult
            pendingBackupOpenResult = null
            val sourceUri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (cb == null) return
            if (sourceUri == null) {
                cb.success(null)
                return
            }
            Thread {
                try {
                    val out = ByteArrayOutputStream()
                    var totalBytes = 0
                    val buffer = ByteArray(8192)
                    var exceeded = false
                    contentResolver.openInputStream(sourceUri)?.use { input ->
                        while (true) {
                            val read = input.read(buffer)
                            if (read <= 0) break
                            totalBytes += read
                            if (totalBytes > MAX_BACKUP_BYTES) {
                                exceeded = true
                                break
                            }
                            out.write(buffer, 0, read)
                        }
                    } ?: throw IllegalStateException("Unable to open selected backup file.")

                    if (exceeded) {
                        runOnUiThread {
                            cb.error("FILE_TOO_LARGE", "Backup file exceeds 2 MB limit.", null)
                        }
                        return@Thread
                    }
                    val content = out.toString(Charsets.UTF_8.name())
                    runOnUiThread { cb.success(content) }
                } catch (e: Exception) {
                    runOnUiThread {
                        cb.error("READ_FAILED", e.message ?: "Failed to read backup file.", null)
                    }
                }
            }.start()
        }
    }

    private fun insertPngToGallery(bytes: ByteArray, fileName: String): Pair<Uri, String> {
        val safeName = if (fileName.endsWith(".png", ignoreCase = true)) fileName else "$fileName.png"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, safeName)
                put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/Mankai")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("MediaStore returned null URI")
            contentResolver.openOutputStream(uri)?.use { out ->
                out.write(bytes)
                out.flush()
            } ?: throw IllegalStateException("Unable to open gallery output stream")

            val done = ContentValues().apply {
                put(MediaStore.Images.Media.IS_PENDING, 0)
            }
            contentResolver.update(uri, done, null, null)
            return Pair(uri, "Pictures/Mankai/$safeName")
        } else {
            @Suppress("DEPRECATION")
            val dir = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES),
                "Mankai"
            )
            if (!dir.exists()) dir.mkdirs()
            val file = File(dir, safeName)
            file.outputStream().use { out ->
                out.write(bytes)
                out.flush()
            }
            MediaScannerConnection.scanFile(this, arrayOf(file.absolutePath), arrayOf("image/png"), null)
            return Pair(Uri.fromFile(file), file.absolutePath)
        }
    }
}

