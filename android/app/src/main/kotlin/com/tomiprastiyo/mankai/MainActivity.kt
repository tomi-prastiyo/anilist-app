package com.tomiprastiyo.mankai

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val WRAPPED_CHANNEL = "com.tomiprastiyo.mankai/wrapped_export"
        private const val THEME_AUDIO_CHANNEL = "com.tomiprastiyo.mankai/theme_audio"
        private const val PROFILE_MEDIA_CHANNEL = "com.tomiprastiyo.mankai/profile_media"
        private const val REQUEST_PICK_IMAGE = 4102
    }

    private var audioChannel: MethodChannel? = null
    private var pendingImagePickResult: MethodChannel.Result? = null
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

    override fun onDestroy() {
        pendingImagePickResult = null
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

