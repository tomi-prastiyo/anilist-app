package com.tomiprastiyo.mankai.notifications

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import com.tomiprastiyo.mankai.MainActivity
import com.tomiprastiyo.mankai.R
import org.json.JSONArray
import java.util.concurrent.TimeUnit

object MankaiNotificationManager {
    const val PREFS_NAME = "mankai_notif_prefs"
    const val KEY_ENABLED = "enabled"
    const val KEY_AIRING_ENABLED = "airing_enabled"
    const val KEY_INBOX_ENABLED = "inbox_enabled"
    const val KEY_INTERVAL_MINUTES = "interval_minutes"
    const val KEY_ACCESS_TOKEN = "access_token"
    const val KEY_ENCRYPTED_ACCESS_TOKEN = "encrypted_access_token"
    const val KEY_ALLOW_REPLIES = "allow_replies"
    const val KEY_ALLOW_SOCIAL = "allow_social"
    const val KEY_ALLOW_AIRING = "allow_airing"
    const val KEY_TITLE_LANGUAGE = "title_language"
    const val KEY_LAST_SEEN_NOTIF_ID = "last_seen_notif_id"
    const val KEY_ALARMS_JSON = "alarms_json"
    const val KEY_SCHEDULED_ALARM_IDS = "scheduled_alarm_ids"

    const val CHANNEL_AIRING = "mankai_airing"
    const val CHANNEL_ANILIST = "mankai_anilist"
    const val EXTRA_ROUTE = "mankai_notif_route"
    const val UNIQUE_WORK_NAME = "mankai_anilist_inbox_poll"

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        val airingChannel = NotificationChannel(
            CHANNEL_AIRING,
            "Episode Airing Reminders",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Notifications when anime episodes in your Watching list are about to air."
        }

        val inboxChannel = NotificationChannel(
            CHANNEL_ANILIST,
            "AniList Notifications",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Background alerts for AniList replies, mentions, likes, follows, and airing updates."
        }

        nm.createNotificationChannel(airingChannel)
        nm.createNotificationChannel(inboxChannel)
    }

    fun hasNotificationPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun showNotification(
        context: Context,
        notifId: Int,
        channelId: String,
        title: String,
        body: String,
        routePayload: String
    ) {
        if (!hasNotificationPermission(context)) return
        ensureChannels(context)

        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_ROUTE, routePayload)
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val pendingIntent = PendingIntent.getActivity(context, notifId, intent, piFlags)

        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_mankai)
            .setColor(0xFFF06292.toInt())
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)

        try {
            NotificationManagerCompat.from(context).notify(notifId, builder.build())
        } catch (_: SecurityException) {
            // Permission revoked concurrently by user
        }
    }

    fun scheduleAiringAlarms(context: Context, alarmsJson: String) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val enabled = prefs.getBoolean(KEY_ENABLED, false)
        val airingEnabled = prefs.getBoolean(KEY_AIRING_ENABLED, true)

        cancelExistingPendingIntents(context)
        if (!enabled || !airingEnabled) {
            prefs.edit().remove(KEY_ALARMS_JSON).apply()
            return
        }

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val nowMs = System.currentTimeMillis()
        val parsed = try {
            JSONArray(alarmsJson)
        } catch (_: Exception) {
            return
        }

        val activeIds = mutableSetOf<String>()
        val keptJson = JSONArray()
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)

        val maxAlarms = minOf(parsed.length(), 30)
        for (i in 0 until maxAlarms) {
            val obj = parsed.optJSONObject(i) ?: continue
            val alarmId = obj.optInt("id", 0)
            val mediaId = obj.optInt("mediaId", 0)
            val episode = obj.optInt("episode", 0)
            val animeTitle = obj.optString("title", "").trim()
            val leadMinutes = obj.optInt("leadMinutes", 0)
            val triggerAtMillis = obj.optLong("triggerAtMillis", 0L)

            if (alarmId == 0 || mediaId <= 0 || episode <= 0 || animeTitle.isEmpty()) continue
            if (triggerAtMillis <= nowMs) continue

            val alarmIntent = Intent(context, AiringAlarmReceiver::class.java).apply {
                putExtra("alarmId", alarmId)
                putExtra("mediaId", mediaId)
                putExtra("episode", episode)
                putExtra("title", animeTitle)
                putExtra("leadMinutes", leadMinutes)
            }
            val pi = PendingIntent.getBroadcast(context, alarmId, alarmIntent, piFlags)

            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
                }
                activeIds.add(alarmId.toString())
                keptJson.put(obj)
            } catch (_: SecurityException) {
                // Skip if system denies alarm scheduling
            }
        }

        prefs.edit()
            .putStringSet(KEY_SCHEDULED_ALARM_IDS, activeIds)
            .putString(KEY_ALARMS_JSON, keptJson.toString())
            .apply()
    }

    private fun cancelExistingPendingIntents(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val existingIds = prefs.getStringSet(KEY_SCHEDULED_ALARM_IDS, emptySet()) ?: emptySet()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        val piFlags = PendingIntent.FLAG_NO_CREATE or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)

        for (idStr in existingIds) {
            val alarmId = idStr.toIntOrNull() ?: continue
            val intent = Intent(context, AiringAlarmReceiver::class.java)
            val pi = PendingIntent.getBroadcast(context, alarmId, intent, piFlags)
            if (pi != null) {
                alarmManager?.cancel(pi)
                pi.cancel()
            }
        }
        prefs.edit().remove(KEY_SCHEDULED_ALARM_IDS).apply()
    }

    fun cancelAllAiringAlarms(context: Context) {
        cancelExistingPendingIntents(context)
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(KEY_ALARMS_JSON)
            .apply()
    }

    fun saveAccessToken(context: Context, token: String?) {
        val trimmed = token?.trim().orEmpty()
        if (trimmed.isEmpty()) {
            clearAccessToken(context)
            return
        }
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val encrypted = MankaiTokenCipher.encrypt(trimmed)
        if (encrypted != null) {
            prefs.edit()
                .putString(KEY_ENCRYPTED_ACCESS_TOKEN, encrypted)
                .remove(KEY_ACCESS_TOKEN)
                .apply()
        } else {
            clearAccessToken(context)
        }
    }

    fun readAccessToken(context: Context): String? {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val encrypted = prefs.getString(KEY_ENCRYPTED_ACCESS_TOKEN, null)
        if (!encrypted.isNullOrBlank()) {
            val decrypted = MankaiTokenCipher.decrypt(encrypted)
            if (!decrypted.isNullOrBlank()) {
                return decrypted
            }
            // Remove unreadable ciphertext so caller doesn't loop on corrupt keystore entries
            prefs.edit().remove(KEY_ENCRYPTED_ACCESS_TOKEN).apply()
            return null
        }

        // One-time migration from legacy plaintext preference
        val legacy = prefs.getString(KEY_ACCESS_TOKEN, null)?.trim()
        if (!legacy.isNullOrBlank()) {
            saveAccessToken(context, legacy)
            return legacy
        }
        return null
    }

    fun clearAccessToken(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(KEY_ENCRYPTED_ACCESS_TOKEN)
            .remove(KEY_ACCESS_TOKEN)
            .apply()
    }

    fun syncConfig(
        context: Context,
        enabled: Boolean,
        airingEnabled: Boolean,
        inboxEnabled: Boolean,
        intervalMinutes: Int,
        accessToken: String?,
        allowReplies: Boolean,
        allowSocial: Boolean,
        allowAiring: Boolean,
        titleLanguage: String,
        baselineLatestId: Int
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!enabled) {
            cancelAll(context)
            return
        }

        val editor = prefs.edit()
            .putBoolean(KEY_ENABLED, true)
            .putBoolean(KEY_AIRING_ENABLED, airingEnabled)
            .putBoolean(KEY_INBOX_ENABLED, inboxEnabled)
            .putInt(KEY_INTERVAL_MINUTES, intervalMinutes.coerceAtLeast(15))
            .putBoolean(KEY_ALLOW_REPLIES, allowReplies)
            .putBoolean(KEY_ALLOW_SOCIAL, allowSocial)
            .putBoolean(KEY_ALLOW_AIRING, allowAiring)
            .putString(KEY_TITLE_LANGUAGE, titleLanguage)

        val existingBaseline = prefs.getInt(KEY_LAST_SEEN_NOTIF_ID, 0)
        if (existingBaseline <= 0 && baselineLatestId > 0) {
            editor.putInt(KEY_LAST_SEEN_NOTIF_ID, baselineLatestId)
        }

        if (!inboxEnabled || accessToken.isNullOrBlank()) {
            editor.remove(KEY_ENCRYPTED_ACCESS_TOKEN).remove(KEY_ACCESS_TOKEN).apply()
            WorkManager.getInstance(context).cancelUniqueWork(UNIQUE_WORK_NAME)
        } else {
            editor.apply()
            saveAccessToken(context, accessToken)
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()
            val workRequest = PeriodicWorkRequestBuilder<AniListInboxWorker>(
                intervalMinutes.coerceAtLeast(15).toLong(),
                TimeUnit.MINUTES
            )
                .setConstraints(constraints)
                .build()
            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                UNIQUE_WORK_NAME,
                ExistingPeriodicWorkPolicy.UPDATE,
                workRequest
            )
        }

        if (!airingEnabled) {
            cancelAllAiringAlarms(context)
        }
        ensureChannels(context)
    }

    fun cancelAll(context: Context) {
        WorkManager.getInstance(context).cancelUniqueWork(UNIQUE_WORK_NAME)
        cancelAllAiringAlarms(context)
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_ENABLED, false)
            .remove(KEY_ENCRYPTED_ACCESS_TOKEN)
            .remove(KEY_ACCESS_TOKEN)
            .apply()
        try {
            NotificationManagerCompat.from(context).cancelAll()
        } catch (_: Exception) {}
    }
}
