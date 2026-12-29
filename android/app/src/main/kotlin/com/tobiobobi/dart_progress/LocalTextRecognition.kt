package com.tobiobobi.dart_progress

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.net.Uri
import android.os.Handler
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.TimeUnit

class LocalTextRecognition(private val context: Context, private val directory: File) {
    private val main = Handler(context.mainLooper)

    fun handle(call: MethodCall, result: MethodChannel.Result) {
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
        Thread {
            try {
                val lines = read(file, rotation, correct)
                main.post { result.success(lines) }
            } catch (_: Exception) {
                main.post { result.error("recognition", "Recognition failed", null) }
            }
        }.start()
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
        val bitmap = BitmapFactory.decodeFile(file.path, options) ?: error("Unreadable photo")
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

    private fun readText(image: InputImage): List<Map<String, Any>> {
        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        try {
            val text = Tasks.await(recognizer.process(image), 45, TimeUnit.SECONDS)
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
