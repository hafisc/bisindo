package com.bisindo.bisindo_translator

import android.graphics.Bitmap
import kotlin.math.min

object YuvUtils {

    /**
     * Konversi langsung plane YUV_420_888 menjadi Bitmap ARGB_8888 tanpa
     * melalui kompresi JPEG sementara agar lebih cepat dan hemat memori.
     */
    fun yuv420ToBitmap(
        yPlane: ByteArray,
        uPlane: ByteArray,
        vPlane: ByteArray,
        width: Int,
        height: Int,
        yRowStride: Int,
        uRowStride: Int,
        vRowStride: Int,
        uPixelStride: Int,
        vPixelStride: Int
    ): Bitmap? {
        if (width <= 0 || height <= 0) return null

        val pixels = IntArray(width * height)
        val uvHeight = height / 2
        val uvWidth = width / 2

        for (row in 0 until height) {
            val yRowOffset = row * yRowStride
            val uvRow = min(row / 2, uvHeight - 1).coerceAtLeast(0)
            val uRowOffset = uvRow * uRowStride
            val vRowOffset = uvRow * vRowStride
            val outRowOffset = row * width

            for (col in 0 until width) {
                val yIndex = yRowOffset + col
                if (yIndex >= yPlane.size) continue

                val uvCol = min(col / 2, uvWidth - 1).coerceAtLeast(0)
                val uIndex = uRowOffset + uvCol * uPixelStride
                val vIndex = vRowOffset + uvCol * vPixelStride

                val yVal = yPlane[yIndex].toInt() and 0xFF
                val uVal = if (uIndex < uPlane.size) (uPlane[uIndex].toInt() and 0xFF) - 128 else 0
                val vVal = if (vIndex < vPlane.size) (vPlane[vIndex].toInt() and 0xFF) - 128 else 0

                val r = (yVal + ((1436 * vVal) shr 10)).coerceIn(0, 255)
                val g = (yVal - ((352 * uVal + 731 * vVal) shr 10)).coerceIn(0, 255)
                val b = (yVal + ((1815 * uVal) shr 10)).coerceIn(0, 255)

                pixels[outRowOffset + col] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
            }
        }

        return Bitmap.createBitmap(pixels, width, height, Bitmap.Config.ARGB_8888)
    }
}

