package com.tobiobobi.dart_progress

import android.Manifest
import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.os.Build
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val photoDirectory get() = File(cacheDir, "capture")
    private var pending: MethodChannel.Result? = null
    private var target: File? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
                            pending = result
                            target = file
                            if (source == "gallery") launchGallery()
                            else if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) launchCamera()
                            else requestPermissions(arrayOf(Manifest.permission.CAMERA), PERMISSION)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun launchGallery() {
        val intent = if (Build.VERSION.SDK_INT >= 33) {
            Intent(MediaStore.ACTION_PICK_IMAGES).setType("image/*")
        } else {
            Intent(Intent.ACTION_OPEN_DOCUMENT).setType("image/*").addCategory(Intent.CATEGORY_OPENABLE)
        }
        launch(intent, GALLERY)
    }

    private fun launchCamera() {
        try {
            val uri = FileProvider.getUriForFile(this, "$packageName.photos", target!!)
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
        if (requestCode == PERMISSION && pending != null) {
            if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) launchCamera()
            else finishPhoto("denied")
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode !in listOf(CAMERA, GALLERY) || pending == null) return
        val file = target ?: return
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
                val options = BitmapFactory.Options().apply { inSampleSize = 8 }
                val bitmap = BitmapFactory.decodeFile(file.path, options) ?: error("Invalid photo")
                bitmap.recycle()
                runOnUiThread { finishPhoto(success = true) }
            } catch (_: Exception) {
                runOnUiThread { finishPhoto("invalid") }
            }
        }.start()
    }

    private fun finishPhoto(error: String? = null, success: Boolean = false) {
        val result = pending
        pending = null
        target = null
        if (error == null) result?.success(success)
        else result?.error(error, "Photo selection failed", null)
    }

    companion object {
        private const val CAMERA = 5101
        private const val GALLERY = 5102
        private const val PERMISSION = 5103
    }
}
