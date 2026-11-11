package com.example.docker_copilot_app

import android.content.Context
import android.content.pm.ApplicationInfo
import com.tencent.bugly.crashreport.CrashReport
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity: FlutterActivity() {
    private var crashReportingInitialized = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.mediasaber.dockerCopilot/native"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "kUpdateWidgetSnapshot" -> {
                    val args = call.arguments as? Map<*, *>
                    if (args == null) {
                        result.error("INVALID_ARGUMENT", "snapshot is required", null)
                        return@setMethodCallHandler
                    }
                    getSharedPreferences("dc_widget", Context.MODE_PRIVATE)
                        .edit()
                        .putString("snapshot", JSONObject(args).toString())
                        .apply()
                    DockerCopilotWidgetProvider.updateAll(this)
                    result.success(true)
                }
                "kInitCrashReporting" -> {
                    if (!crashReportingInitialized) {
                        val isDebug = (applicationInfo.flags and
                            ApplicationInfo.FLAG_DEBUGGABLE) != 0
                        CrashReport.initCrashReport(
                            applicationContext,
                            "00ea2e47f0",
                            isDebug
                        )
                        crashReportingInitialized = true
                    }
                    result.success(true)
                }
                "kReportCrash" -> {
                    val message = call.argument<String>("message") ?: "Dart crash"
                    val stack = call.argument<String>("stack") ?: ""
                    if (crashReportingInitialized) {
                        CrashReport.postCatchedException(
                            Throwable("$message\n$stack")
                        )
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
