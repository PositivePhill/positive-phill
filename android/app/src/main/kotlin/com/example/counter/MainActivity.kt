package com.mycompany.CounterApp

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun getInitialRoute(): String? {
        return if (intent?.getBooleanExtra(EXTRA_OPEN_GLANCE, false) == true) {
            "/glance"
        } else {
            super.getInitialRoute()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "positive_phill/glance",
        ).setMethodCallHandler { call, result ->
            if (call.method != "publish") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val line = call.argument<String>("line").orEmpty()
            val room = call.argument<String>("room").orEmpty()
            GlanceWidgetProvider.save(applicationContext, line, room)
            GlanceWidgetProvider.refreshAll(applicationContext)
            result.success(null)
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "positive_phill/stay",
        ).setMethodCallHandler { call, result ->
            if (call.method != "keepAwake") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val enabled = call.arguments as? Boolean ?: false
            if (enabled) {
                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            } else {
                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            }
            result.success(null)
        }
    }

    companion object {
        const val EXTRA_OPEN_GLANCE = "open_glance"
    }
}
