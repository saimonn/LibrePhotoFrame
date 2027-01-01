package io.github.saimonn.librephotoframe

import android.content.Context
import android.os.Build
import android.view.Surface
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class DisplayRotationHandler(private val context: Context) {
    companion object {
        private const val CHANNEL = "io.github.saimonn.librephotoframe/display_rotation"
    }

    fun configureChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getRotation" -> result.success(currentRotationDegrees())
                "getDisplayMetrics" -> result.success(currentDisplayMetrics())
                else -> result.notImplemented()
            }
        }
    }

    private fun currentDisplayMetrics(): Map<String, Any> {
        val metrics = context.resources.displayMetrics
        val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val bounds = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            @Suppress("DEPRECATION")
            windowManager.currentWindowMetrics.bounds
        } else {
            val size = android.graphics.Point()
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.getRealSize(size)
            android.graphics.Rect(0, 0, size.x, size.y)
        }

        return mapOf(
            "xdpi" to metrics.xdpi.toDouble(),
            "ydpi" to metrics.ydpi.toDouble(),
            "density" to metrics.density.toDouble(),
            "widthPx" to bounds.width(),
            "heightPx" to bounds.height(),
            "rotation" to currentRotationDegrees(),
        )
    }

    private fun currentRotationDegrees(): Int {
        val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        val rotation = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            context.display?.rotation ?: @Suppress("DEPRECATION") windowManager.defaultDisplay.rotation
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.rotation
        }

        return when (rotation) {
            Surface.ROTATION_90 -> 90
            Surface.ROTATION_180 -> 180
            Surface.ROTATION_270 -> 270
            else -> 0
        }
    }
}
