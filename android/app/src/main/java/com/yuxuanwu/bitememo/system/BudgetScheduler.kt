package com.yuxuanwu.bitememo.system

import android.content.Context
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import com.yuxuanwu.bitememo.worker.BudgetNotificationWorker
import java.util.concurrent.TimeUnit

object BudgetScheduler {
    fun schedule(context: Context) {
        val request = PeriodicWorkRequestBuilder<BudgetNotificationWorker>(12, TimeUnit.HOURS)
            .addTag("budget-alerts")
            .build()
        WorkManager.getInstance(context).enqueueUniquePeriodicWork(
            "budget-alerts",
            ExistingPeriodicWorkPolicy.UPDATE,
            request
        )
    }
}
