package com.mycompany.CounterApp

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.appwidget.AppWidgetProviderInfo
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.widget.RemoteViews
import com.mycompany.CounterApp.R

class GlanceWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        updateWidget(context, appWidgetManager, appWidgetId)
    }

    companion object {
        private const val PREFS = "positive_phill_glance"
        private const val KEY_LINE = "line"
        private const val KEY_ROOM = "room"

        fun save(context: Context, line: String, room: String) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_LINE, line)
                .putString(KEY_ROOM, room)
                .apply()
        }

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                android.content.ComponentName(context, GlanceWidgetProvider::class.java),
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            id: Int,
        ) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val line = prefs.getString(KEY_LINE, null)
                ?: "Open Positive Phill for today's line."
            val room = prefs.getString(KEY_ROOM, null) ?: "Positive Phill"
            val options = manager.getAppWidgetOptions(id)
            val category = options.getInt(
                AppWidgetManager.OPTION_APPWIDGET_HOST_CATEGORY,
                AppWidgetProviderInfo.WIDGET_CATEGORY_HOME_SCREEN,
            )
            val layout = if (category == AppWidgetProviderInfo.WIDGET_CATEGORY_KEYGUARD) {
                R.layout.glance_widget_keyguard
            } else {
                R.layout.glance_widget
            }
            val views = RemoteViews(context.packageName, layout)
            views.setTextViewText(R.id.glance_room, room)
            views.setTextViewText(R.id.glance_line, line)

            val launch = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(MainActivity.EXTRA_OPEN_GLANCE, true)
            }
            val pending = PendingIntent.getActivity(
                context,
                0,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.glance_root, pending)
            manager.updateAppWidget(id, views)
        }
    }
}
