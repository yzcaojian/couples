package com.couples.couples_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class CouplesWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val label = widgetData.getString("small_label", "想你了") ?: "想你了"
        val code = widgetData.getString("small_code", "miss_you") ?: "miss_you"
        val sent = widgetData.getBoolean("widget_sent_flash", false)
        val paired = widgetData.getBoolean("is_paired", false)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_small)
            if (!paired) {
                views.setTextViewText(R.id.widget_label, "去绑定 TA")
                views.setTextViewText(R.id.widget_hint, "点开 App")
            } else if (sent) {
                views.setTextViewText(R.id.widget_label, "已发送 ♥")
                views.setTextViewText(R.id.widget_hint, "")
            } else {
                views.setTextViewText(R.id.widget_label, label)
                views.setTextViewText(R.id.widget_hint, "点我发送")
            }

            val uri = Uri.parse("couplesapp://send?code=$code")
            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri),
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

class CouplesMediumWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val codes = (widgetData.getString("medium_codes", "miss_you,call,good_night,poke") ?: "")
            .split(",")
        val labels = (widgetData.getString("medium_labels", "想你了,呼叫,晚安,戳戳") ?: "")
            .split("|")
        val btnIds = intArrayOf(R.id.widget_btn_0, R.id.widget_btn_1, R.id.widget_btn_2, R.id.widget_btn_3)

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_medium)
            val partner = widgetData.getString("partner_name", "TA") ?: "TA"
            views.setTextViewText(R.id.widget_medium_title, "发给 $partner ♥")

            for (i in btnIds.indices) {
                val code = codes.getOrElse(i) { "miss_you" }
                val label = labels.getOrElse(i) { code }
                views.setTextViewText(btnIds[i], label)
                val uri = Uri.parse("couplesapp://send?code=$code")
                views.setOnClickPendingIntent(
                    btnIds[i],
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri),
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
