package com.deershop.eye_close

import android.widget.Toast
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var exitToast: Toast? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.deershop.eye_close/exit_toast")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "show" -> {
                        exitToast?.cancel()
                        exitToast = Toast.makeText(
                            applicationContext,
                            "뒤로가기를 한 번 더 누르면 종료됩니다.",
                            Toast.LENGTH_SHORT
                        ).also { it.show() }
                    }
                    "cancel" -> {
                        exitToast?.cancel()
                        exitToast = null
                    }
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            }
    }
}
