package com.example.docker_copilot_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.mediasaber.dockerCopilot/native"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "kReloadToken" -> {
                    // 简单实现，只返回成功状态
                    // 在Android端，我们可能不需要像iOS那样存储token
                    result.success(0)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}
