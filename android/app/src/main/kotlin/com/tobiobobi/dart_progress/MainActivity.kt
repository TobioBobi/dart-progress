package com.tobiobobi.dart_progress

import android.Manifest
import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.provider.MediaStore
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts.PickVisualMedia
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream

class MainActivity : FlutterActivity() {
    private val photoDirectory get() = File(cacheDir, "capture")
    private data class PhotoRequest(val result: MethodChannel.Result, val file: File, val activityCode: Int)
    private var pending: PhotoRequest? = null
    private sealed interface BackupRequest {
        val result: MethodChannel.Result
        data class Export(override val result: MethodChannel.Result, val content: String) : BackupRequest
        data class Import(override val result: MethodChannel.Result) : BackupRequest
    }
    private class BackupTooLarge : Exception()
    private var pendingBackup: BackupRequest? = null
    private var textRecognition: LocalTextRecognition? = null
    private var premium: PlayPremium? = null
    private var advertising: MobileAdvertising? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        advertising?.close()
        val ads = MobileAdvertising(this)
        advertising = ads
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dart_progress/advertising")
            .setMethodCallHandler(ads::handle)
        premium?.close()
        val premiumChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dart_progress/premium")
        val billing = PlayPremium(this, premiumChannel)
        premium = billing
        premiumChannel.setMethodCallHandler(billing::handle)
        textRecognition?.close()
        val recognition = LocalTextRecognition(applicationContext, photoDirectory)
        textRecognition = recognition
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dart_progress/recognition")
            .setMethodCallHandler(recognition::handle)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dart_progress/backup")
            .setMethodCallHandler { call, result ->
                if (call.method == "import") {
                    if (pendingBackup != null) {
                        result.error("unavailable", "Backup import unavailable", null)
                    } else {
                        pendingBackup = BackupRequest.Import(result)
                        try {
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
                                .addCategory(Intent.CATEGORY_OPENABLE)
                                .setType("*/*")
                            startActivityForResult(intent, BACKUP_IMPORT)
                        } catch (_: Exception) {
                            finishBackup(error = "unavailable")
                        }
                    }
                } else if (call.method != "export") {
                    result.notImplemented()
                } else {
                    val filename = call.argument<String>("filename")
                    val content = call.argument<String>("content")
                    if (pendingBackup != null || filename == null || content == null) {
                        result.error("unavailable", "Backup export unavailable", null)
                    } else {
                        pendingBackup = BackupRequest.Export(result, content)
                        try {
                            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                                .addCategory(Intent.CATEGORY_OPENABLE)
                                .setType("application/json")
                                .putExtra(Intent.EXTRA_TITLE, filename)
                            startActivityForResult(intent, BACKUP)
                        } catch (_: Exception) {
                            finishBackup(error = "unavailable")
                        }
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dart_progress/photos")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "directory" -> result.success(photoDirectory.absolutePath)
                    "pick" -> {
                        val file = call.argument<String>("path")?.let(::File)
                        val source = call.argument<String>("source")
                        if (pending != null || file == null ||
                            !file.canonicalPath.startsWith(photoDirectory.canonicalPath + File.separator) ||
                            source !in listOf("camera", "gallery")) {
                            result.error("unavailable", "Photo selection unavailable", null)
                        } else {
                            pending = PhotoRequest(result, file, if (source == "gallery") GALLERY else CAMERA)
                            if (source == "gallery") launchGallery()
                            else if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) launchCamera()
                            else requestPermissions(arrayOf(Manifest.permission.CAMERA), PERMISSION)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onResume() {
        super.onResume()
        premium?.onResume()
    }

    override fun onDestroy() {
        advertising?.close()
        premium?.close()
        textRecognition?.close()
        super.onDestroy()
    }

    private fun launchGallery() {
        try {
            val request = PickVisualMediaRequest.Builder().setMediaType(PickVisualMedia.ImageOnly).build()
            launch(PickVisualMedia().createIntent(this, request), GALLERY)
        } catch (_: Exception) {
            finishPhoto("unavailable")
        }
    }

    private fun launchCamera() {
        try {
            val request = pending ?: return
            val uri = FileProvider.getUriForFile(this, "$packageName.photos", request.file)
            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
                .putExtra(MediaStore.EXTRA_OUTPUT, uri)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            intent.clipData = ClipData.newRawUri("photo", uri)
            launch(intent, CAMERA)
        } catch (_: Exception) {
            finishPhoto("unavailable")
        }
    }

    private fun launch(intent: Intent, request: Int) {
        try {
            startActivityForResult(intent, request)
        } catch (_: Exception) {
            finishPhoto("unavailable")
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION && pending?.activityCode == CAMERA) {
            if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) launchCamera()
            else finishPhoto("denied")
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == BACKUP_IMPORT) {
            if (pendingBackup !is BackupRequest.Import) return
            if (resultCode != Activity.RESULT_OK) {
                finishBackup(success = null)
                return
            }
            Thread {
                try {
                    val uri = data?.data ?: error("Missing backup")
                    val bytes = contentResolver.openInputStream(uri)?.use(::readBackup)
                        ?: error("Unreadable backup")
                    runOnUiThread { finishBackup(success = bytes) }
                } catch (_: BackupTooLarge) {
                    runOnUiThread { finishBackup(error = "too_large") }
                } catch (_: Exception) {
                    runOnUiThread { finishBackup(error = "read_failed") }
                }
            }.start()
            return
        }
        if (requestCode == BACKUP) {
            val request = pendingBackup as? BackupRequest.Export ?: return
            if (resultCode != Activity.RESULT_OK) {
                finishBackup()
                return
            }
            val uri = data?.data
            if (uri == null) {
                finishBackup(error = "unavailable")
                return
            }
            Thread {
                try {
                    contentResolver.openOutputStream(uri, "wt")?.use { output ->
                        output.write(request.content.toByteArray(Charsets.UTF_8))
                        output.flush()
                    } ?: error("Unwritable backup")
                    runOnUiThread { finishBackup(success = true) }
                } catch (_: Exception) {
                    runOnUiThread { finishBackup(error = "write_failed") }
                }
            }.start()
            return
        }
        val request = pending ?: return
        if (requestCode != request.activityCode) return
        val file = request.file
        if (requestCode == CAMERA) {
            val uri = FileProvider.getUriForFile(this, "$packageName.photos", file)
            revokeUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
        }
        if (resultCode != Activity.RESULT_OK) {
            finishPhoto(success = false)
            return
        }
        Thread {
            try {
                if (requestCode == GALLERY) {
                    val uri = data?.data ?: error("Missing photo")
                    contentResolver.openInputStream(uri)?.use { input ->
                        file.outputStream().use { output -> input.copyTo(output) }
                    } ?: error("Unreadable photo")
                }
                val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(file.path, options)
                if (options.outWidth <= 0 || options.outHeight <= 0) error("Invalid photo")
                options.inJustDecodeBounds = false
                options.inSampleSize = 1
                while (maxOf(options.outWidth, options.outHeight) / options.inSampleSize > 1024) {
                    options.inSampleSize *= 2
                }
                val bitmap = BitmapFactory.decodeFile(file.path, options) ?: error("Invalid photo")
                bitmap.recycle()
                runOnUiThread { finishPhoto(success = true) }
            } catch (_: Exception) {
                runOnUiThread { finishPhoto("invalid") }
            }
        }.start()
    }

    private fun finishPhoto(error: String? = null, success: Boolean = false) {
        val result = pending?.result
        pending = null
        if (error == null) result?.success(success)
        else result?.error(error, "Photo selection failed", null)
    }

    private fun finishBackup(error: String? = null, success: Any? = false) {
        val result = pendingBackup?.result
        pendingBackup = null
        if (error == null) result?.success(success)
        else result?.error(error, "Backup operation failed", null)
    }

    private fun readBackup(input: InputStream): ByteArray {
        // Reserve heap space for the byte-array copies made by the platform channel.
        val limit = Runtime.getRuntime().maxMemory() / 8
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        while (true) {
            val count = input.read(buffer)
            if (count < 0) return output.toByteArray()
            if (output.size().toLong() + count > limit) throw BackupTooLarge()
            output.write(buffer, 0, count)
        }
    }

    companion object {
        private const val CAMERA = 5101
        private const val GALLERY = 5102
        private const val PERMISSION = 5103
        private const val BACKUP = 5104
        private const val BACKUP_IMPORT = 5105
    }
}
