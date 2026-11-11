package com.example.docker_copilot_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.widget.RemoteViews
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class DockerCopilotWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateAll(context)
    }

    companion object {
        private const val PREFS = "dc_widget"
        private const val KEY = "snapshot"

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, DockerCopilotWidgetProvider::class.java)
            )
            ids.forEach { updateWidget(context, manager, it) }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int
        ) {
            val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(KEY, null)
            val data = raw?.let { runCatching { JSONObject(it) }.getOrNull() }
            val views = RemoteViews(context.packageName, R.layout.docker_copilot_widget)
            val reachable = data?.optBoolean("isReachable", false) ?: false
            val serverName = data?.optString("serverName", "")
                ?.takeIf { it.isNotBlank() }
                ?: "打开 App 同步"
            val updateCount = data?.optInt("updateCount", 0) ?: 0
            val containerCount = data?.optInt("containerCount", 0) ?: 0
            val runningCount = data?.optInt("runningCount", 0) ?: 0
            val updatedAt = data?.optLong("updatedAt", 0L) ?: 0L
            val lastSuccessfulAt = data?.optLong("lastSuccessfulAt", 0L) ?: 0L
            val error = data?.optString("errorMessage", "") ?: ""

            views.setTextViewText(R.id.widget_server, serverName)
            views.setTextViewText(
                R.id.widget_updates,
                if (updateCount > 0) "$updateCount 待更新" else "全部最新"
            )
            views.setTextColor(
                R.id.widget_updates,
                if (updateCount > 0) Color.rgb(255, 159, 10) else Color.rgb(52, 199, 89)
            )
            views.setTextViewText(R.id.widget_containers, containerCount.toString())
            views.setTextViewText(
                R.id.widget_running,
                "$runningCount 运行中"
            )
            views.setTextViewText(
                R.id.widget_footer,
                if (reachable) {
                    "更新于 ${formatTime(updatedAt)}"
                } else {
                    val time = if (lastSuccessfulAt > 0) {
                        " · 数据时间 ${formatTime(lastSuccessfulAt)}"
                    } else {
                        ""
                    }
                    "${error.ifBlank { "连接失败" }}$time"
                }
            )
            views.setTextColor(
                R.id.widget_footer,
                if (reachable) Color.rgb(140, 150, 168) else Color.rgb(255, 159, 10)
            )

            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pending)
            manager.updateAppWidget(widgetId, views)
        }

        private fun formatTime(value: Long): String {
            if (value <= 0) return "未知"
            return SimpleDateFormat("MM-dd HH:mm", Locale.getDefault())
                .format(Date(value))
        }
    }
}
