package com.yuanzhe.my_anime.downloads

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import com.yuanzhe.my_anime.MainActivity

/**
 * Foreground service keeping active Phase 2 downloads alive while the app moves
 * to the background on Android. Started only when `activeCount > 0` and stopped
 * automatically once all tasks pause or finish.
 */
class DownloadForegroundService : Service() {

    companion object {
        private const val CHANNEL_ID = "myanime_downloads_active"
        private const val NOTIF_ID = 42071
        private const val EXTRA_ACTIVE_COUNT = "activeCount"
        private const val EXTRA_TITLE = "title"
        private const val EXTRA_PROGRESS = "progress"
        private const val EXTRA_CONTENT_TITLE = "contentTitle"

        /**
         * Purpose: Start or update the active download/transfer notification, or stop the service when idle.
         * Inputs: `context`, `activeCount`, current task `title`, optional `progress` (`0..100` or `-1` indeterminate), and optional `contentTitle`.
         * Returns: None.
         * Side effects: Starts/updates or stops `DownloadForegroundService`.
         * Notes: Swallows background-start restrictions cleanly if the OS blocks foreground promotion.
         */
        fun update(
            context: Context,
            activeCount: Int,
            title: String,
            progress: Int,
            contentTitle: String? = null
        ) {
            val intent = Intent(context, DownloadForegroundService::class.java).apply {
                putExtra(EXTRA_ACTIVE_COUNT, activeCount)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_PROGRESS, progress)
                if (!contentTitle.isNullOrEmpty()) {
                    putExtra(EXTRA_CONTENT_TITLE, contentTitle)
                }
            }
            if (activeCount <= 0) {
                context.stopService(intent)
                return
            }
            try {
                context.startForegroundService(intent)
            } catch (_: Throwable) {
                // App may be restricted from background foreground-service launch; best effort.
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    /**
     * Purpose: Ensure the low-importance download notification channel exists on service creation.
     * Inputs: None.
     * Returns: None.
     * Side effects: Registers `myanime_downloads_active` notification channel.
     * Notes: Uses `IMPORTANCE_LOW` so progress updates stay silent.
     */
    override fun onCreate() {
        super.onCreate()
        val manager = getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Downloads",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Active episode downloads"
            setShowBadge(false)
        }
        manager?.createNotificationChannel(channel)
    }

    /**
     * Purpose: Promote to foreground or update progress notification for active downloads.
     * Inputs: `intent`, `flags`, `startId`.
     * Returns: `START_NOT_STICKY`.
     * Side effects: Displays or updates the foreground notification; stops service if `activeCount <= 0`.
     * Notes: Uses `FOREGROUND_SERVICE_TYPE_DATA_SYNC` on Android 10+.
     */
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val activeCount = intent?.getIntExtra(EXTRA_ACTIVE_COUNT, 0) ?: 0
        if (activeCount <= 0) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        val title = intent?.getStringExtra(EXTRA_TITLE).orEmpty()
        val progress = intent?.getIntExtra(EXTRA_PROGRESS, -1) ?: -1
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val customContentTitle = intent?.getStringExtra(EXTRA_CONTENT_TITLE)
        val contentTitle = if (!customContentTitle.isNullOrEmpty()) {
            customContentTitle
        } else if (activeCount == 1) {
            "Downloading 1 item"
        } else {
            "Downloading $activeCount items"
        }
        val builder = Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(contentTitle)
            .setContentText(if (title.isNotEmpty()) title else "MyAnime!!!!!")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(pendingIntent)

        if (progress in 0..100) {
            builder.setProgress(100, progress, false)
        } else {
            builder.setProgress(0, 0, true)
        }

        val notification = builder.build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIF_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
            )
        } else {
            startForeground(NOTIF_ID, notification)
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }
}
