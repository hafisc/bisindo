package com.bisindo.bisindo_translator

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Matrix
import android.os.SystemClock
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.framework.image.MPImage
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult

class HandLandmarkerHelper(
    private val context: Context,
    private val listener: LandmarkerListener
) {
    private var handLandmarker: HandLandmarker? = null
    private var lastTimestampMs: Long = 0

    @Volatile
    var lastError: String? = null
        private set

    companion object {
        private const val TAG = "HandLandmarkerHelper"
        const val MODEL_NAME = "hand_landmarker.task"
    }

    init {
        setupHandLandmarker()
    }

    @Synchronized
    fun ensureInitialized(): Boolean {
        if (handLandmarker == null) {
            setupHandLandmarker()
        }
        return handLandmarker != null
    }

    @Synchronized
    fun setupHandLandmarker() {
        try {
            val baseOptions = BaseOptions.builder()
                .setModelAssetPath(MODEL_NAME)
                .build()

            val options = HandLandmarker.HandLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setMinHandDetectionConfidence(0.5f)
                .setMinTrackingConfidence(0.5f)
                .setMinHandPresenceConfidence(0.5f)
                .setNumHands(2)
                .setRunningMode(RunningMode.LIVE_STREAM)
                .setResultListener { result: HandLandmarkerResult, _: MPImage ->
                    listener.onResults(result)
                }
                .setErrorListener { error: RuntimeException ->
                    val message = error.message ?: "Unknown MediaPipe error"
                    lastError = message
                    Log.e(TAG, "MediaPipe error: $message", error)
                    listener.onError(message)
                }
                .build()

            handLandmarker = HandLandmarker.createFromOptions(context, options)
            lastError = null
        } catch (e: Throwable) {
            // UnsatisfiedLinkError (native lib tidak tersedia untuk ABI ini, mis. emulator
            // x86_64) adalah Error, bukan Exception, sehingga harus ditangkap sebagai Throwable
            // agar aplikasi tidak crash saat start.
            handLandmarker = null
            val message = "Gagal inisialisasi MediaPipe: ${e.message ?: e.javaClass.simpleName}"
            lastError = message
            Log.e(TAG, message, e)
            listener.onError(message)
        }
    }

    @Synchronized
    fun isAvailable(): Boolean = handLandmarker != null

    @Synchronized
    fun detectLiveStream(bitmap: Bitmap, rotationDegrees: Int = 0) {
        if (handLandmarker == null) {
            setupHandLandmarker()
            if (handLandmarker == null) return
        }

        try {
            val processedBitmap = if (rotationDegrees != 0) {
                val matrix = Matrix().apply { postRotate(rotationDegrees.toFloat()) }
                Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
            } else {
                bitmap
            }
            if (processedBitmap !== bitmap && !bitmap.isRecycled) {
                bitmap.recycle()
            }

            val mpImage = BitmapImageBuilder(processedBitmap).build()

            // Pastikan timestamp selalu strictly monotonically increasing
            var frameTime = SystemClock.uptimeMillis()
            if (frameTime <= lastTimestampMs) {
                frameTime = lastTimestampMs + 1
            }
            lastTimestampMs = frameTime

            handLandmarker?.detectAsync(mpImage, frameTime)
        } catch (e: Throwable) {
            val message = "Error detectAsync: ${e.message ?: e.javaClass.simpleName}"
            lastError = message
            Log.e(TAG, message, e)
            listener.onError(message)
        }
    }

    @Synchronized
    fun close() {
        try {
            handLandmarker?.close()
        } catch (e: Exception) {
            Log.e(TAG, "Error close: ${e.message}", e)
        } finally {
            handLandmarker = null
            lastTimestampMs = 0
        }
    }

    interface LandmarkerListener {
        fun onResults(result: HandLandmarkerResult)
        fun onError(error: String)
    }
}
