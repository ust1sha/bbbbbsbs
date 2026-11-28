package com.barashik.barashik

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class BarashikWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_barashik).apply {
                val openAppIntent =
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
                setOnClickPendingIntent(R.id.widget_root, openAppIntent)

                val pose = widgetData.getString("calf_pose", null) ?: "sit"
                val mood = widgetData.getString("calf_mood", null) ?: "Сыт и спокоен ✨"
                val note = widgetData.getString("calf_note", null)
                    ?: "Напиши тёплую записку партнёру 💌"
                val sender = widgetData.getString("calf_note_sender", null) ?: "Телёнок-курьер"
                val satiety = widgetData.getString("calf_satiety", null) ?: "🥛 80%"
                val tygidyk = widgetData.getString("calf_tygidyk", null) ?: "⚡ 0%"
                val satietyNum = widgetData.getInt("calf_satiety_num", 80).coerceIn(0, 100)
                val streak = widgetData.getString("calf_streak", null) ?: "🔥 0 дн."
                val partnerStatus = widgetData.getString("calf_partner_status", null) ?: ""

                setTextViewText(R.id.widget_mood, mood)
                setTextViewText(R.id.widget_note, note)
                setTextViewText(R.id.widget_note_sender, sender)
                setTextViewText(R.id.widget_satiety, satiety)
                setTextViewText(R.id.widget_tygidyk, tygidyk)
                setTextViewText(R.id.widget_streak, streak)
                setTextViewText(R.id.widget_partner_status, partnerStatus)
                setProgressBar(R.id.widget_satiety_bar, 100, satietyNum, false)

                val imagePath = widgetData.getString("calf_image", null)
                val bitmap = try {
                    if (!imagePath.isNullOrEmpty()) BitmapFactory.decodeFile(imagePath) else null
                } catch (_: Throwable) {
                    null
                }
                if (bitmap != null) {
                    setImageViewBitmap(R.id.widget_calf_image, bitmap)
                } else {
                    val fallbackDrawable = when (pose) {
                        "run" -> R.drawable.calf_run
                        "happy" -> R.drawable.calf_happy
                        else -> R.drawable.calf_sit
                    }
                    setImageViewResource(R.id.widget_calf_image, fallbackDrawable)
                }
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
