package com.learnpoint.mobile

import android.Manifest
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.MediaScannerConnection
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val DOWNLOAD_CHANNEL = "com.learnpoint.mobile/device_download"
        private const val ANTI_CHEAT_SOUND_CHANNEL = "learnpoint/anti_cheat_sound"
        private const val REQUEST_STORAGE_PERMISSION = 4102
    }

    private var pendingBytes: ByteArray? = null
    private var pendingFileName: String? = null
    private var pendingMimeType: String? = null
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // 1. Channel untuk menyimpan dan membuka file dari folder Download
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOWNLOAD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveImageToDownloads" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName = call.argument<String>("fileName") ?: "Jadwal_Pelajaran.png"
                        val mimeType = call.argument<String>("mimeType") ?: "image/png"

                        if (bytes == null || bytes.isEmpty()) {
                            result.error("INVALID_BYTES", "Data gambar kosong.", null)
                            return@setMethodCallHandler
                        }

                        handleSaveImage(bytes, fileName, mimeType, result)
                    }

                    "openSavedUri" -> {
                        val contentUriStr = call.argument<String>("contentUri")
                        val filePath = call.argument<String>("filePath")
                        val mimeType = call.argument<String>("mimeType") ?: "image/*"
                        val opened = openSavedFile(contentUriStr, filePath, mimeType)
                        result.success(opened)
                    }

                    else -> result.notImplemented()
                }
            }

        // 2. Channel untuk buzzer peringatan anti-cheat ujian
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ANTI_CHEAT_SOUND_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "playAlarm") {
                    val type = call.argument<String>("type") ?: "warning"
                    playBeepPattern(type == "locked")
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun playBeepPattern(isLocked: Boolean) {
        try {
            val handler = Handler(Looper.getMainLooper())
            val toneGen = ToneGenerator(AudioManager.STREAM_MUSIC, 100)

            if (isLocked) {
                // 3 bunyi buzzer tegas untuk status Terkunci
                toneGen.startTone(ToneGenerator.TONE_PROP_BEEP, 220)
                handler.postDelayed({ toneGen.startTone(ToneGenerator.TONE_PROP_NACK, 220) }, 300)
                handler.postDelayed({ toneGen.startTone(ToneGenerator.TONE_PROP_BEEP, 350) }, 600)
                handler.postDelayed({ toneGen.release() }, 1050)
            } else {
                // 2 bunyi beep singkat untuk Peringatan 1-2
                toneGen.startTone(ToneGenerator.TONE_PROP_BEEP2, 360)
                handler.postDelayed({ toneGen.release() }, 450)
            }
        } catch (_: Exception) {
            // Abaikan jika perangkat tidak mendukung ToneGenerator
        }
    }

    private fun handleSaveImage(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        result: MethodChannel.Result,
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            saveViaMediaStore(bytes, fileName, mimeType, result)
            return
        }

        val hasPermission = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.WRITE_EXTERNAL_STORAGE,
        ) == PackageManager.PERMISSION_GRANTED

        if (hasPermission) {
            saveLegacyDownload(bytes, fileName, mimeType, result)
            return
        }

        if (pendingResult != null) {
            result.error("IN_PROGRESS", "Proses unduhan lain sedang menunggu izin.", null)
            return
        }

        pendingBytes = bytes
        pendingFileName = fileName
        pendingMimeType = mimeType
        pendingResult = result

        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
            REQUEST_STORAGE_PERMISSION,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_STORAGE_PERMISSION) return

        val callback = pendingResult ?: return
        val bytes = pendingBytes
        val fileName = pendingFileName ?: "Jadwal_Pelajaran.png"
        val mimeType = pendingMimeType ?: "image/png"

        pendingResult = null
        pendingBytes = null
        pendingFileName = null
        pendingMimeType = null

        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        if (!granted || bytes == null) {
            callback.error(
                "PERMISSION_DENIED",
                "Izin penyimpanan ditolak sehingga file tidak dapat disimpan.",
                null,
            )
            return
        }

        saveLegacyDownload(bytes, fileName, mimeType, callback)
    }

    private fun saveViaMediaStore(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        result: MethodChannel.Result,
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            saveLegacyDownload(bytes, fileName, mimeType, result)
            return
        }

        try {
            val resolver = contentResolver
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }

            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: run {
                    result.error("INSERT_FAILED", "Gagal membuat file di folder Download.", null)
                    return
                }

            try {
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                    stream.flush()
                } ?: throw IllegalStateException("Output stream tidak tersedia.")

                val updateValues = ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                resolver.update(uri, updateValues, null, null)

                result.success(
                    mapOf(
                        "fileName" to fileName,
                        "contentUri" to uri.toString(),
                        "locationLabel" to "folder Download",
                    ),
                )
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                result.error("WRITE_FAILED", "Gagal menulis gambar: ${e.message}", null)
            }
        } catch (e: Exception) {
            result.error("SAVE_FAILED", "Gagal menyimpan ke Download: ${e.message}", null)
        }
    }

    @Suppress("DEPRECATION")
    private fun saveLegacyDownload(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        result: MethodChannel.Result,
    ) {
        try {
            val downloadsDir = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_DOWNLOADS,
            )
            if (!downloadsDir.exists()) {
                downloadsDir.mkdirs()
            }

            val targetFile = uniqueTargetFile(downloadsDir, fileName)
            FileOutputStream(targetFile).use { stream ->
                stream.write(bytes)
                stream.flush()
            }

            MediaScannerConnection.scanFile(
                this,
                arrayOf(targetFile.absolutePath),
                arrayOf(mimeType),
            ) { _, scannedUri ->
                runOnUiThread {
                    result.success(
                        mapOf(
                            "fileName" to targetFile.name,
                            "filePath" to targetFile.absolutePath,
                            "contentUri" to scannedUri?.toString(),
                            "locationLabel" to "folder Download",
                        ),
                    )
                }
            }
        } catch (e: Exception) {
            result.error("SAVE_FAILED", "Gagal menyimpan file ke Download: ${e.message}", null)
        }
    }

    private fun uniqueTargetFile(directory: File, fileName: String): File {
        val dotIndex = fileName.lastIndexOf('.')
        val stem = if (dotIndex > 0) fileName.substring(0, dotIndex) else fileName
        val ext = if (dotIndex > 0) fileName.substring(dotIndex) else ""

        var candidate = File(directory, fileName)
        var counter = 1
        while (candidate.exists()) {
            candidate = File(directory, "${stem}_($counter)$ext")
            counter++
        }
        return candidate
    }

    private fun openSavedFile(
        contentUriStr: String?,
        filePath: String?,
        mimeType: String,
    ): Boolean {
        return try {
            val uri = when {
                !contentUriStr.isNullOrBlank() -> Uri.parse(contentUriStr)
                !filePath.isNullOrBlank() -> Uri.fromFile(File(filePath))
                else -> return false
            }

            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, mimeType)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}