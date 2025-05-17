package com.example.docker_copilot_app

import android.content.ComponentName
import android.content.pm.PackageManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.mediasaber.dockerCopilot/native"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateAppIcon" -> {
                    val iconName = call.argument<String>("iconName")
                    if (iconName != null) {
                        try {
                            val packageManager = packageManager
                            val componentName = ComponentName(this, MainActivity::class.java)
                            
                            // 禁用所有 Activity 和 alias
                            packageManager.setComponentEnabledSetting(
                                componentName,
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                                PackageManager.DONT_KILL_APP
                            )
                            
                            val mainIconAlias = ComponentName(this, ".MainActivityAlias_main_icon")
                            packageManager.setComponentEnabledSetting(
                                mainIconAlias,
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                                PackageManager.DONT_KILL_APP
                            )
                            
                            val dockerCopilotIconAlias = ComponentName(this, ".MainActivityAlias_docker_copilot_icon")
                            packageManager.setComponentEnabledSetting(
                                dockerCopilotIconAlias,
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                                PackageManager.DONT_KILL_APP
                            )
                            
                            // 启用选定的 alias
                            val selectedAlias = when (iconName) {
                                "main_icon" -> mainIconAlias
                                "docker_copilot_icon" -> dockerCopilotIconAlias
                                else -> componentName // 如果没有匹配，则启用主 Activity
                            }
                            
                            packageManager.setComponentEnabledSetting(
                                selectedAlias,
                                PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                                PackageManager.DONT_KILL_APP
                            )
                            
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ICON_UPDATE_ERROR", e.message, null)
                        }
                    } else {
                        result.error("INVALID_ICON_NAME", "Icon name is null", null)
                    }
                }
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
