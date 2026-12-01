package com.tomiprastiyo.mankai.notifications

import android.content.Context
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL

class AniListInboxWorker(
    appContext: Context,
    workerParams: WorkerParameters
) : Worker(appContext, workerParams) {

    companion object {
        private const val ANILIST_GRAPHQL_URL = "https://graphql.anilist.co"
        private const val SUMMARY_NOTIF_ID = 900900

        private const val NOTIFICATIONS_QUERY = """
            query PollAniListNotifications {
              Page(page: 1, perPage: 10) {
                notifications(resetNotificationCount: false) {
                  __typename
                  ... on AiringNotification {
                    id
                    type
                    animeId
                    episode
                    contexts
                    media {
                      id
                      title {
                        romaji
                        english
                        native
                        userPreferred
                      }
                    }
                  }
                  ... on FollowingNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                  }
                  ... on ActivityLikeNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                  }
                  ... on ActivityReplyNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                  }
                  ... on ActivityReplySubscribedNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                  }
                  ... on ActivityMentionNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                  }
                  ... on ActivityMessageNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                  }
                  ... on ActivityReplyLikeNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                  }
                  ... on ThreadCommentMentionNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                    thread {
                      title
                    }
                  }
                  ... on ThreadCommentReplyNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                    thread {
                      title
                    }
                  }
                  ... on ThreadCommentLikeNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                    thread {
                      title
                    }
                  }
                  ... on ThreadLikeNotification {
                    id
                    type
                    context
                    user {
                      name
                    }
                    thread {
                      title
                    }
                  }
                  ... on RelatedMediaAdditionNotification {
                    id
                    type
                    context
                    mediaId
                    media {
                      id
                      title {
                        romaji
                        english
                        native
                        userPreferred
                      }
                    }
                  }
                  ... on MediaDataChangeNotification {
                    id
                    type
                    context
                    mediaId
                    media {
                      id
                      title {
                        romaji
                        english
                        native
                        userPreferred
                      }
                    }
                  }
                  ... on MediaMergeNotification {
                    id
                    type
                    context
                    mediaId
                    media {
                      id
                      title {
                        romaji
                        english
                        native
                        userPreferred
                      }
                    }
                  }
                }
              }
            }
        """
    }

    override fun doWork(): Result {
        val prefs = applicationContext.getSharedPreferences(
            MankaiNotificationManager.PREFS_NAME,
            Context.MODE_PRIVATE
        )
        val enabled = prefs.getBoolean(MankaiNotificationManager.KEY_ENABLED, false)
        val inboxEnabled = prefs.getBoolean(MankaiNotificationManager.KEY_INBOX_ENABLED, true)
        val token = prefs.getString(MankaiNotificationManager.KEY_ACCESS_TOKEN, null)

        if (!enabled || !inboxEnabled || token.isNullOrBlank()) {
            return Result.success()
        }

        val allowReplies = prefs.getBoolean(MankaiNotificationManager.KEY_ALLOW_REPLIES, true)
        val allowSocial = prefs.getBoolean(MankaiNotificationManager.KEY_ALLOW_SOCIAL, true)
        val allowAiring = prefs.getBoolean(MankaiNotificationManager.KEY_ALLOW_AIRING, false)
        val titleLanguage = prefs.getString(MankaiNotificationManager.KEY_TITLE_LANGUAGE, "ROMAJI") ?: "ROMAJI"

        val responsePair = postGraphQl(token)
        val statusCode = responsePair.first
        val bodyStr = responsePair.second

        if (statusCode == 401) {
            prefs.edit().remove(MankaiNotificationManager.KEY_ACCESS_TOKEN).apply()
            return Result.success()
        }
        if (statusCode !in 200..299 || bodyStr.isNullOrBlank()) {
            return if (statusCode == 0 || statusCode >= 500 || statusCode == 429) {
                Result.retry()
            } else {
                Result.success()
            }
        }

        val notifications = try {
            val root = JSONObject(bodyStr)
            val data = root.optJSONObject("data") ?: return Result.success()
            val page = data.optJSONObject("Page") ?: return Result.success()
            page.optJSONArray("notifications") ?: return Result.success()
        } catch (_: Exception) {
            return Result.success()
        }

        if (notifications.length() == 0) return Result.success()

        var maxId = 0
        for (i in 0 until notifications.length()) {
            val item = notifications.optJSONObject(i) ?: continue
            val id = item.optInt("id", 0)
            if (id > maxId) maxId = id
        }
        if (maxId <= 0) return Result.success()

        val lastSeenId = prefs.getInt(MankaiNotificationManager.KEY_LAST_SEEN_NOTIF_ID, 0)
        if (lastSeenId <= 0) {
            // Establish silent baseline so first sync doesn't flood historical alerts
            prefs.edit().putInt(MankaiNotificationManager.KEY_LAST_SEEN_NOTIF_ID, maxId).apply()
            return Result.success()
        }

        if (maxId <= lastSeenId) return Result.success()

        val fresh = mutableListOf<JSONObject>()
        for (i in 0 until notifications.length()) {
            val item = notifications.optJSONObject(i) ?: continue
            val id = item.optInt("id", 0)
            if (id > lastSeenId && shouldNotifyType(item.optString("type"), allowReplies, allowSocial, allowAiring)) {
                fresh.add(item)
            }
        }

        prefs.edit().putInt(MankaiNotificationManager.KEY_LAST_SEEN_NOTIF_ID, maxId).apply()
        if (fresh.isEmpty()) return Result.success()

        if (fresh.size > 4) {
            MankaiNotificationManager.showNotification(
                context = applicationContext,
                notifId = SUMMARY_NOTIF_ID,
                channelId = MankaiNotificationManager.CHANNEL_ANILIST,
                title = "Mankai • ${fresh.size} new AniList alerts",
                body = formatSummaryLine(fresh[0], titleLanguage) + " and ${fresh.size - 1} more",
                routePayload = "notifications"
            )
            return Result.success()
        }

        for (item in fresh) {
            val id = item.optInt("id", SUMMARY_NOTIF_ID)
            val type = item.optString("type", "")
            val formatted = formatNotification(item, titleLanguage)
            val animeId = item.optInt("animeId", item.optInt("mediaId", 0))
            val routePayload = if (type == "AIRING" && animeId > 0) "media:$animeId" else "notifications"
            MankaiNotificationManager.showNotification(
                context = applicationContext,
                notifId = id,
                channelId = MankaiNotificationManager.CHANNEL_ANILIST,
                title = formatted.first,
                body = formatted.second,
                routePayload = routePayload
            )
        }

        return Result.success()
    }

    private fun shouldNotifyType(
        type: String,
        allowReplies: Boolean,
        allowSocial: Boolean,
        allowAiring: Boolean
    ): Boolean {
        return when (type) {
            "ACTIVITY_REPLY",
            "ACTIVITY_REPLY_SUBSCRIBED",
            "ACTIVITY_MENTION",
            "ACTIVITY_MESSAGE",
            "THREAD_COMMENT_MENTION",
            "THREAD_COMMENT_REPLY" -> allowReplies

            "FOLLOWING",
            "ACTIVITY_LIKE",
            "ACTIVITY_REPLY_LIKE",
            "THREAD_COMMENT_LIKE",
            "THREAD_LIKE" -> allowSocial

            "AIRING",
            "RELATED_MEDIA_ADDITION",
            "MEDIA_DATA_CHANGE",
            "MEDIA_MERGE" -> allowAiring

            else -> allowReplies || allowSocial
        }
    }

    private fun resolveMediaTitle(media: JSONObject?, titleLanguage: String): String {
        val titleObj = media?.optJSONObject("title") ?: return "Anime"
        val key = when (titleLanguage.uppercase()) {
            "ENGLISH" -> "english"
            "NATIVE" -> "native"
            else -> "romaji"
        }
        return titleObj.optString(key).takeIf { it.isNotBlank() && it != "null" }
            ?: titleObj.optString("userPreferred").takeIf { it.isNotBlank() && it != "null" }
            ?: titleObj.optString("romaji").takeIf { it.isNotBlank() && it != "null" }
            ?: "Anime"
    }

    private fun formatSummaryLine(item: JSONObject, titleLanguage: String): String {
        val pair = formatNotification(item, titleLanguage)
        return pair.second
    }

    private fun formatNotification(item: JSONObject, titleLanguage: String): Pair<String, String> {
        val type = item.optString("type", "")
        val userName = item.optJSONObject("user")?.optString("name").orEmpty().ifBlank { "Someone" }
        val contextText = item.optString("context", "").trim()
        val media = item.optJSONObject("media")
        val mediaTitle = resolveMediaTitle(media, titleLanguage)

        return when (type) {
            "AIRING" -> {
                val ep = item.optInt("episode", 0)
                val body = if (ep > 0) "Episode $ep aired" else "New episode aired"
                Pair(mediaTitle, body)
            }
            "FOLLOWING" -> Pair("AniList", "$userName started following you")
            "ACTIVITY_LIKE" -> Pair("AniList", "$userName liked your activity")
            "ACTIVITY_REPLY_LIKE" -> Pair("AniList", "$userName liked your activity reply")
            "ACTIVITY_REPLY" -> Pair("New Reply", "$userName replied to your activity")
            "ACTIVITY_REPLY_SUBSCRIBED" -> Pair("Subscribed Thread", "$userName also replied to an activity")
            "ACTIVITY_MENTION" -> Pair("Mention", "$userName mentioned you in an activity")
            "ACTIVITY_MESSAGE" -> Pair("Direct Message", "$userName sent you a message")
            "THREAD_COMMENT_MENTION", "THREAD_COMMENT_REPLY", "THREAD_COMMENT_LIKE", "THREAD_LIKE" -> {
                val threadTitle = item.optJSONObject("thread")?.optString("title").orEmpty()
                val action = contextText.ifBlank { "interacted with your forum post" }
                val suffix = if (threadTitle.isNotBlank()) " in $threadTitle" else ""
                Pair("Forum Notification", "$userName $action$suffix")
            }
            "RELATED_MEDIA_ADDITION", "MEDIA_DATA_CHANGE", "MEDIA_MERGE" -> {
                val msg = if (contextText.isNotBlank()) "$mediaTitle: $contextText" else "$mediaTitle updated"
                Pair("AniList Update", msg)
            }
            else -> Pair("AniList", if (contextText.isNotBlank()) "$userName $contextText" else "You have a new AniList notification")
        }
    }

    private fun postGraphQl(token: String): Pair<Int, String?> {
        var conn: HttpURLConnection? = null
        return try {
            val url = URL(ANILIST_GRAPHQL_URL)
            conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "POST"
                connectTimeout = 10_000
                readTimeout = 12_000
                doOutput = true
                setRequestProperty("Content-Type", "application/json")
                setRequestProperty("Accept", "application/json")
                setRequestProperty("Authorization", "Bearer $token")
            }
            val payload = JSONObject().put("query", NOTIFICATIONS_QUERY).toString()
            OutputStreamWriter(conn.outputStream, Charsets.UTF_8).use { writer ->
                writer.write(payload)
                writer.flush()
            }
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val body = stream?.let {
                BufferedReader(InputStreamReader(it, Charsets.UTF_8)).use { reader -> reader.readText() }
            }
            Pair(code, body)
        } catch (_: Exception) {
            Pair(0, null)
        } finally {
            conn?.disconnect()
        }
    }
}
