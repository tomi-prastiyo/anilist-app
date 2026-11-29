package com.tomiprastiyo.mankai

import android.content.ContentValues
import android.content.Intent
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val WRAPPED_CHANNEL = "com.tomiprastiyo.mankai/wrapped_export"
    }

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

