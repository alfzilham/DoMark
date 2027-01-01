package com.domark.domark

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/** Once a day: is there a newer release? One notification per version. No push service. */
class UpdateWorker(context: Context, params: WorkerParameters) : Worker(context, params) {

    override fun doWork(): Result {
        val address = inputData.getString(URL) ?: return Result.failure()
        val feed = try {
            val connection = URL(address).openConnection() as HttpURLConnection
            connection.connectTimeout = 15_000
            connection.readTimeout = 15_000
            try {
                if (connection.responseCode != 200) return Result.success()
                JSONObject(connection.inputStream.bufferedReader().use { it.readText() })
            } finally {
                connection.disconnect()
            }
        } catch (e: Exception) {
            return Result.success()
        }
        val code = feed.optLong("versionCode")
        val version = feed.optString("version")
        val context = applicationContext
        val seen = context.getSharedPreferences("domark_update", Context.MODE_PRIVATE)
        if (code <= UpdateBridge.versionCode(context) || code <= seen.getLong("notified", 0)) return Result.success()
        if (notify(context, version)) seen.edit().putLong("notified", code).apply()
        return Result.success()
    }

    private fun notify(context: Context, version: String): Boolean {
        val manager = NotificationManagerCompat.from(context)
        if (!manager.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    context.getString(R.string.update_channel_name),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            )
        }
        val open = PendingIntent.getActivity(
            context,
            1,
            Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return try {
            manager.notify(
                1002,
                NotificationCompat.Builder(context, CHANNEL_ID)
                    .setSmallIcon(R.drawable.ic_notification_domark)
                    .setContentTitle(context.getString(R.string.update_notification_title, version))
                    .setContentText(context.getString(R.string.update_notification_body))
                    .setContentIntent(open)
                    .setAutoCancel(true)
                    .build(),
            )
            true
        } catch (e: SecurityException) {
            false
        }
    }

    companion object {
        const val URL = "url"
        private const val CHANNEL_ID = "domark_update"
    }
}
