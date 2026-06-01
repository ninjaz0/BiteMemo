package com.yuxuanwu.bitememo

import android.app.Application
import com.yuxuanwu.bitememo.domain.SeedData
import com.yuxuanwu.bitememo.system.AppShortcuts
import com.yuxuanwu.bitememo.system.BudgetScheduler
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

class BiteMemoApplication : Application() {
    lateinit var container: AppContainer
        private set

    private val appScope = CoroutineScope(SupervisorJob() + Dispatchers.Default)

    override fun onCreate() {
        super.onCreate()
        container = AppContainer(this)
        AppShortcuts.publish(this)
        BudgetScheduler.schedule(this)
        appScope.launch {
            SeedData.ensureSeeded(container.dao)
            container.exchangeRateRepository.refreshIfNeeded(force = false)
        }
    }
}
