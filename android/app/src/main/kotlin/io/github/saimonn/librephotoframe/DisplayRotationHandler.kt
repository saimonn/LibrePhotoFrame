package io.github.saimonn.librephotoframe

import android.content.Context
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
                "getRotation" -> result.success(currentRotation())
                else -> result.notImplemented()
            }
        }
    }

    private fun currentRotation(): Int {
        val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        return windowManager.defaultDisplay.rotation
    }
}
