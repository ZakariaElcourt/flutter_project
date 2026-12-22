package com.example.ai_learning_dashboard

import android.app.*
import android.content.Intent
import android.os.*

/** Runs only during a user-started interval. No account token or network access. */
class FocusService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val prefs by lazy { getSharedPreferences("focus", MODE_PRIVATE) }
    private val notifications by lazy { getSystemService(NotificationManager::class.java) }

    override fun onBind(intent: Intent?) = null

    private fun notification(end: Long): Notification {
        val active = end != 0L
        val channel = if (active) "focus_timer" else "focus_done"
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            notifications.createNotificationChannel(NotificationChannel(channel, if (active) "Pomodoro" else "Pomodoro ✓",
                if (active) NotificationManager.IMPORTANCE_LOW else NotificationManager.IMPORTANCE_DEFAULT))
            Notification.Builder(this, channel)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val open = PendingIntent.getActivity(this, 713, Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        return builder.setContentIntent(open).setSmallIcon(R.drawable.ic_study_reminder)
            .setContentTitle(prefs.getString(if (active) "label" else "done", "Pomodoro"))
            .setOngoing(active).setAutoCancel(!active).setWhen(if (active) end else System.currentTimeMillis())
            .setUsesChronometer(active).setChronometerCountDown(active)
            .setCategory(Notification.CATEGORY_STOPWATCH).build()
    }

    private val tick = object : Runnable {
        override fun run() {
            val end = prefs.getLong("end", 0L)
            val remaining = end - System.currentTimeMillis()
            if (remaining > 0) {
                handler.postDelayed(this, minOf(remaining, 1000L))
                return
            }
            if (end != 0L && notifications.areNotificationsEnabled()) {
                notifications.notify(7311, notification(0))
            }
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        handler.removeCallbacks(tick)
        val end = prefs.getLong("end", 0L)
        if (end == 0L) {
            stopSelf()
            return START_NOT_STICKY
        }
        notifications.cancel(7311)
        startForeground(7310, notification(end))
        handler.post(tick)
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        super.onDestroy()
    }
}
