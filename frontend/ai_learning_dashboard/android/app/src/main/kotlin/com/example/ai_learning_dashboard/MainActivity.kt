package com.example.ai_learning_dashboard

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.Intent
import android.os.Build
import android.content.pm.PackageManager

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dashboard/focus")
            .setMethodCallHandler { call, result ->
                val service = Intent(this, FocusService::class.java)
                try {
                    when (call.method) {
                        "start" -> {
                            if (Build.VERSION.SDK_INT >= 33 &&
                                checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                                requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 712)
                            }
                            val prefs = getSharedPreferences("focus", MODE_PRIVATE)
                            prefs.edit().clear()
                                .putString("owner", call.argument<String>("owner"))
                                .putInt("module", call.argument<Int>("module")!!)
                                .putLong("end", call.argument<Number>("end")!!.toLong())
                                .putInt("minutes", call.argument<Int>("minutes") ?: 25)
                                .putInt("pauseMinutes", call.argument<Int>("pauseMinutes") ?: 5)
                                .putBoolean("rest", call.argument<Boolean>("rest")!!)
                                .putString("label", call.argument<String>("label"))
                                .putString("done", call.argument<String>("done"))
                                .apply()
                            if (Build.VERSION.SDK_INT >= 26) startForegroundService(service)
                            else startService(service)
                            result.success(null)
                        }
                        "state" -> result.success(getSharedPreferences("focus", MODE_PRIVATE).all)
                        "stop" -> {
                            getSharedPreferences("focus", MODE_PRIVATE).edit().clear().apply()
                            stopService(service)
                            getSystemService(android.app.NotificationManager::class.java).cancel(7311)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("focus", e.message, null)
                }
            }
    }
}
