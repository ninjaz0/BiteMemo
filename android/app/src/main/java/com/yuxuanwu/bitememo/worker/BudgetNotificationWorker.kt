package com.yuxuanwu.bitememo.worker

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import com.yuxuanwu.bitememo.AppContainer
import com.yuxuanwu.bitememo.R
import com.yuxuanwu.bitememo.domain.StatsPeriod
import com.yuxuanwu.bitememo.domain.StatisticsCalculator

class BudgetNotificationWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val container = AppContainer(applicationContext)
        val settings = container.dao.getSettings() ?: return Result.success()
        if (!settings.budgetAlertEnabled) return Result.success()
        val records = container.dao.getRecords()
        val summary = StatisticsCalculator.summarize(records, StatsPeriod.Month)
        val limit = settings.monthlyBudgetAmount ?: return Result.success()
        if (limit <= 0 || summary.totalAmount / limit < settings.budgetAlertThreshold) return Result.success()
        sendNotification(summary.totalAmount, limit, settings.statisticsCurrency)
        return Result.success()
    }

    private fun sendNotification(spent: Double, limit: Double, currency: String) {
        val channelId = "budget"
        val channel = NotificationChannel(channelId, "预算提醒", NotificationManager.IMPORTANCE_DEFAULT)
        applicationContext.getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ActivityCompat.checkSelfPermission(applicationContext, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        val notification = NotificationCompat.Builder(applicationContext, channelId)
            .setSmallIcon(R.drawable.ic_shortcut_history)
            .setContentTitle("预算接近上限")
            .setContentText("本月已用 $currency ${"%.2f".format(spent)} / ${"%.2f".format(limit)}")
            .setAutoCancel(true)
            .build()
        NotificationManagerCompat.from(applicationContext).notify(301, notification)
    }
}
