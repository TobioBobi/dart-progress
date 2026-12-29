package com.tobiobobi.dart_progress

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min

/** Finds a display against a surrounding background without supplied screen coordinates. */
object ScreenCorrection {
    fun rectify(source: Bitmap): Bitmap? {
        val scale = min(1f, 1400f / max(source.width, source.height))
        val sample = if (scale == 1f) source else Bitmap.createScaledBitmap(
            source, (source.width * scale).toInt(), (source.height * scale).toInt(), true
        )
        val corners = try { findCorners(sample) } finally { if (sample !== source) sample.recycle() }
            ?: return null
        for (index in corners.indices) corners[index] /= scale
        val width = max(distance(corners, 0, 2), distance(corners, 6, 4)).toInt()
        val height = max(distance(corners, 0, 6), distance(corners, 2, 4)).toInt()
        if (height < 100 || width.toDouble() / height !in 1.35..2.2) return null
        // The entire image is already an axis-aligned display.
        val full = floatArrayOf(0f, 0f, (source.width - 1).toFloat(), 0f,
            (source.width - 1).toFloat(), (source.height - 1).toFloat(), 0f, (source.height - 1).toFloat())
        if (corners.indices.all { kotlin.math.abs(corners[it] - full[it]) < 4 / scale }) return null
        val aligned = kotlin.math.abs(corners[1] - corners[3]) < 3 / scale &&
            kotlin.math.abs(corners[5] - corners[7]) < 3 / scale &&
            kotlin.math.abs(corners[0] - corners[6]) < 3 / scale &&
            kotlin.math.abs(corners[2] - corners[4]) < 3 / scale
        if (aligned) {
            val left = min(corners[0], corners[6]).toInt().coerceIn(0, source.width - 1)
            val top = min(corners[1], corners[3]).toInt().coerceIn(0, source.height - 1)
            val right = (max(corners[2], corners[4]).toInt() + 1).coerceIn(left + 1, source.width)
            val bottom = (max(corners[5], corners[7]).toInt() + 1).coerceIn(top + 1, source.height)
            if (left == 0 && top == 0 && right == source.width && bottom == source.height) return null
            return Bitmap.createBitmap(source, left, top, right - left, bottom - top)
        }
        val target = floatArrayOf(0f, 0f, (width - 1).toFloat(), 0f,
            (width - 1).toFloat(), (height - 1).toFloat(), 0f, (height - 1).toFloat())
        val transform = Matrix()
        if (!transform.setPolyToPoly(corners, 0, target, 0, 4)) return null
        return Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).also { bitmap ->
            Canvas(bitmap).drawBitmap(source, transform, Paint(Paint.FILTER_BITMAP_FLAG))
        }
    }

    private fun distance(points: FloatArray, first: Int, second: Int) =
        hypot(points[first] - points[second], points[first + 1] - points[second + 1])

    private fun findCorners(bitmap: Bitmap): FloatArray? {
        val width = bitmap.width
        val height = bitmap.height
        if (width < 100 || height < 100) return null
        val pixels = IntArray(width * height)
        bitmap.getPixels(pixels, 0, width, 0, 0, width, height)
        val border = ArrayList<Int>(2 * width + 2 * height)
        for (x in 0 until width) {
            border.add(pixels[x])
            border.add(pixels[(height - 1) * width + x])
        }
        for (y in 0 until height) {
            border.add(pixels[y * width])
            border.add(pixels[y * width + width - 1])
        }
        fun median(channel: (Int) -> Int) = border.map(channel).sorted()[border.size / 2]
        val red = median(Color::red)
        val green = median(Color::green)
        val blue = median(Color::blue)
        val foreground = BooleanArray(pixels.size) { i ->
            val pixel = pixels[i]
            maxOf(kotlin.math.abs(Color.red(pixel) - red), kotlin.math.abs(Color.green(pixel) - green),
                kotlin.math.abs(Color.blue(pixel) - blue)) > 12
        }
        val closed = boxFilter(boxFilter(foreground, width, height, true), width, height, false)
        val queue = IntArray(pixels.size)
        var largest = 0
        var result: FloatArray? = null
        for (index in closed.indices) {
            if (!closed[index]) continue
            var read = 0
            var write = 1
            closed[index] = false
            queue[0] = index
            var minSum = Int.MAX_VALUE
            var maxSum = Int.MIN_VALUE
            var minDiff = Int.MAX_VALUE
            var maxDiff = Int.MIN_VALUE
            val corners = FloatArray(8)
            while (read < write) {
                val position = queue[read++]
                val x = position % width
                val y = position / width
                val sum = x + y
                val diff = y - x
                if (sum < minSum) { minSum = sum; corners[0] = x.toFloat(); corners[1] = y.toFloat() }
                if (diff < minDiff) { minDiff = diff; corners[2] = x.toFloat(); corners[3] = y.toFloat() }
                if (sum > maxSum) { maxSum = sum; corners[4] = x.toFloat(); corners[5] = y.toFloat() }
                if (diff > maxDiff) { maxDiff = diff; corners[6] = x.toFloat(); corners[7] = y.toFloat() }
                fun visit(neighbor: Int) {
                    if (!closed[neighbor]) return
                    closed[neighbor] = false
                    queue[write++] = neighbor
                }
                if (x > 0) visit(position - 1)
                if (x < width - 1) visit(position + 1)
                if (y > 0) visit(position - width)
                if (y < height - 1) visit(position + width)
            }
            if (write > largest) {
                largest = write
                result = corners
            }
        }
        if (largest < pixels.size * .25) return null
        val polygon = result ?: return null
        var area = 0f
        for (index in 0..3) {
            val next = (index + 1) % 4
            area += polygon[index * 2] * polygon[next * 2 + 1] - polygon[next * 2] * polygon[index * 2 + 1]
        }
        // Reject non-screen shapes and incomplete or very curved foreground areas.
        if (area <= 0f || largest / (area / 2) < .75f) return null
        return polygon
    }

    /** Nine-pixel rectangular dilation or erosion using a summed-area table. */
    private fun boxFilter(mask: BooleanArray, width: Int, height: Int, dilate: Boolean): BooleanArray {
        val stride = width + 1
        val integral = IntArray(stride * (height + 1))
        for (y in 0 until height) {
            var sum = 0
            for (x in 0 until width) {
                if (mask[y * width + x]) sum++
                integral[(y + 1) * stride + x + 1] = sum + integral[y * stride + x + 1]
            }
        }
        return BooleanArray(mask.size) { index ->
            val x = index % width
            val y = index / width
            val left = max(0, x - 4)
            val top = max(0, y - 4)
            val right = min(width, x + 5)
            val bottom = min(height, y + 5)
            val count = integral[bottom * stride + right] - integral[top * stride + right] -
                integral[bottom * stride + left] + integral[top * stride + left]
            if (dilate) count > 0 else count == (right - left) * (bottom - top)
        }
    }
}
