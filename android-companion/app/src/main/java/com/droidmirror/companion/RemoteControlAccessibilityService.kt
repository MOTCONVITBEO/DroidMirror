package com.droidmirror.companion

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.content.Context
import android.graphics.Path
import android.os.Handler
import android.os.Looper
import android.util.DisplayMetrics
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import org.json.JSONObject

class RemoteControlAccessibilityService : AccessibilityService() {

    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        WebSocketClientManager.commandHandler = { jsonText ->
            handleRemoteCommand(jsonText)
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Không cần xử lý sự kiện giao diện
    }

    override fun onInterrupt() {
        // Không cần xử lý
    }

    override fun onDestroy() {
        super.onDestroy()
        if (instance === this) {
            instance = null
        }
        WebSocketClientManager.commandHandler = null
    }

    private fun handleRemoteCommand(jsonText: String) {
        try {
            val json = JSONObject(jsonText)
            when (json.optString("type")) {
                "tap" -> {
                    val normX = json.optDouble("x", -1.0)
                    val normY = json.optDouble("y", -1.0)
                    if (normX in 0.0..1.0 && normY in 0.0..1.0) {
                        mainHandler.post { performTap(normX, normY) }
                    }
                }
                "swipe" -> {
                    val x1 = json.optDouble("x1", -1.0)
                    val y1 = json.optDouble("y1", -1.0)
                    val x2 = json.optDouble("x2", -1.0)
                    val y2 = json.optDouble("y2", -1.0)
                    val duration = json.optLong("duration", 280L).coerceIn(50L, 2000L)
                    if (x1 in 0.0..1.0 && y1 in 0.0..1.0 && x2 in 0.0..1.0 && y2 in 0.0..1.0) {
                        mainHandler.post { performSwipe(x1, y1, x2, y2, duration) }
                    }
                }
                "key" -> {
                    val code = json.optString("code")
                    mainHandler.post { performNavigationKey(code) }
                }
            }
        } catch (_: Exception) {
            // Bỏ qua JSON không hợp lệ
        }
    }

    private fun performTap(normX: Double, normY: Double) {
        val (width, height) = getScreenSize()
        val x = (normX * width).toFloat()
        val y = (normY * height).toFloat()

        val path = Path().apply { moveTo(x, y) }
        val stroke = GestureDescription.StrokeDescription(path, 0L, 60L)
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        dispatchGesture(gesture, null, null)
    }

    private fun performSwipe(
        startX: Double,
        startY: Double,
        endX: Double,
        endY: Double,
        durationMs: Long
    ) {
        val (width, height) = getScreenSize()
        val x1 = (startX * width).toFloat()
        val y1 = (startY * height).toFloat()
        val x2 = (endX * width).toFloat()
        val y2 = (endY * height).toFloat()

        val path = Path().apply {
            moveTo(x1, y1)
            lineTo(x2, y2)
        }
        val stroke = GestureDescription.StrokeDescription(path, 0L, durationMs)
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        dispatchGesture(gesture, null, null)
    }

    private fun performNavigationKey(code: String) {
        when (code) {
            "BACK" -> performGlobalAction(GLOBAL_ACTION_BACK)
            "HOME" -> performGlobalAction(GLOBAL_ACTION_HOME)
            "RECENTS" -> performGlobalAction(GLOBAL_ACTION_RECENTS)
        }
    }

    @Suppress("DEPRECATION")
    private fun getScreenSize(): Pair<Int, Int> {
        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val metrics = DisplayMetrics()
        wm.defaultDisplay.getRealMetrics(metrics)
        return metrics.widthPixels to metrics.heightPixels
    }

    companion object {
        @Volatile
        var instance: RemoteControlAccessibilityService? = null
            private set

        fun isEnabled(): Boolean = instance != null
    }
}
