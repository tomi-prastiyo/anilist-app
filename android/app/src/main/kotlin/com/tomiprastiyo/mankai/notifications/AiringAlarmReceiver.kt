package com.tomiprastiyo.mankai.notifications

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AiringAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences(
            MankaiNotificationManager.PREFS_NAME,
            Context.MODE_PRIVATE
        )
        if (!prefs.getBoolean(MankaiNotificationManager.KEY_ENABLED, false) ||
            !prefs.getBoolean(MankaiNotificationManager.KEY_AIRING_ENABLED, true)
        ) {
            return
        }

        val alarmId = intent.getIntExtra("alarmId", 0)
        val mediaId = intent.getIntExtra("mediaId", 0)
        val episode = intent.getIntExtra("episode", 0)
        val title = intent.getStringExtra("title") ?: return
        val leadMinutes = intent.getIntExtra("leadMinutes", 0)
        if (mediaId <= 0 || episode <= 0) return

        val body = if (leadMinutes > 0) {
            "Episode $episode airs in $leadMinutes min"
        } else {
            "Episode $episode is airing now!"
        }

        val notifId = if (alarmId != 0) alarmId else mediaId * 1000 + episode
        MankaiNotificationManager.showNotification(
            context = context,
            notifId = notifId,
            channelId = MankaiNotificationManager.CHANNEL_AIRING,
            title = title,
            body = body,
            routePayload = "media:$mediaId"
        )
    }
}

class BootRescheduleReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        val prefs = context.getSharedPreferences(
            MankaiNotificationManager.PREFS_NAME,
            Context.MODE_PRIVATE
        )
        if (!prefs.getBoolean(MankaiNotificationManager.KEY_ENABLED, false) ||
            !prefs.getBoolean(MankaiNotificationManager.KEY_AIRING_ENABLED, true)
        ) {
            return
        }
        val alarmsJson = prefs.getString(MankaiNotificationManager.KEY_ALARMS_JSON, null)
        if (!alarmsJson.isNullOrBlank()) {
            MankaiNotificationManager.scheduleAiringAlarms(context, alarmsJson)
        }
    }
}
