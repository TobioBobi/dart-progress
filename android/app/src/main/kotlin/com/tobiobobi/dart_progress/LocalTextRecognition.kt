package com.tobiobobi.dart_progress

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Handler
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicReference

class LocalTextRecognition(private val context: Context, private val directory: File) {
    private val main = Handler(context.mainLooper)
    private val executor = Executors.newSingleThreadExecutor()
    private val latest = AtomicReference<String?>()

    fun close() {
        latest.set(null)
        executor.shutdown()
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "cancel") {
            val path = call.argument<String>("path")
            latest.updateAndGet { if (it == path) null else it }
            result.success(null)
            return
        }
        if (call.method != "read") {
            result.notImplemented()
            return
        }
        val file = call.argument<String>("path")?.let(::File)
        val rotation = call.argument<Int>("rotation") ?: 0
        val correct = call.argument<Boolean>("correct") ?: false
        if (file == null || !file.canonicalPath.startsWith(directory.canonicalPath + File.separator) ||
            rotation !in listOf(0, 90, 180, 270)) {
            result.error("invalid", "Invalid recognition input", null)
            return
        }
        latest.set(file.path)
        executor.execute {
            try {
                // Only one ML Kit task holds image memory at a time. Requests
                // superseded before decoding are completed without doing work.
                val lines = if (latest.get() == file.path) read(file, rotation, correct) else emptyList()
                main.post { result.success(if (latest.get() == file.path) lines else emptyList()) }
            } catch (_: Exception) {
                main.post { result.error("recognition", "Recognition failed", null) }
            }
        }
    }

    private fun read(file: File, rotation: Int, correct: Boolean): List<Map<String, Any>> {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, options)
        if (options.outWidth <= 0 || options.outHeight <= 0) error("Unreadable photo")
        // Keep the original display and EXIF orientation for normal-sized images.
        // Very large captures are sampled during decoding to bound native memory.
        if (rotation == 0 && !correct && options.outWidth.toLong() * options.outHeight <= 16_000_000L) {
            return readText(InputImage.fromFilePath(context, Uri.fromFile(file)))
        }
        options.inJustDecodeBounds = false
        options.inSampleSize = 1
        while (maxOf(options.outWidth, options.outHeight) / options.inSampleSize > 3072) options.inSampleSize *= 2
        val decoded = BitmapFactory.decodeFile(file.path, options) ?: error("Unreadable photo")
        val bitmap = try { normalizeExif(decoded, file) } catch (error: Exception) {
            decoded.recycle()
            throw error
        }
        if (bitmap !== decoded) decoded.recycle()
        try {
            if (!correct) return readText(InputImage.fromBitmap(bitmap, rotation))
            val upright = if (rotation == 0) bitmap else Bitmap.createBitmap(
                bitmap, 0, 0, bitmap.width, bitmap.height,
                Matrix().apply { postRotate(rotation.toFloat()) }, true
            )
            try {
                val corrected = ScreenCorrection.rectify(upright) ?: return emptyList()
                try {
                    return readText(InputImage.fromBitmap(corrected, 0))
                } finally {
                    corrected.recycle()
                }
            } finally {
                if (upright !== bitmap) upright.recycle()
            }
        } finally {
            bitmap.recycle()
        }
    }

    private fun normalizeExif(bitmap: Bitmap, file: File): Bitmap {
        val orientation = try {
            ExifInterface(file.path).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
        } catch (_: java.io.IOException) {
            ExifInterface.ORIENTATION_NORMAL
        }
        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.setScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.setRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.setScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> { matrix.setRotate(90f); matrix.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.setRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> { matrix.setRotate(-90f); matrix.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.setRotate(-90f)
        }
        return if (matrix.isIdentity) bitmap else Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }

    private fun readText(image: InputImage): List<Map<String, Any>> {
        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        try {
            val text = Tasks.await(recognizer.process(image))
            return text.textBlocks.flatMap { it.lines }.mapNotNull { line ->
                line.boundingBox?.let { box ->
                    mapOf("text" to line.text, "box" to listOf(box.left, box.top, box.right, box.bottom))
                }
            }
        } finally {
            recognizer.close()
        }
    }
}
