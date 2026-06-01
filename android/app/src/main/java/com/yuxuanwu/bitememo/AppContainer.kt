package com.yuxuanwu.bitememo

import android.content.Context
import com.yuxuanwu.bitememo.data.AppDatabase
import com.yuxuanwu.bitememo.domain.BackupRepository
import com.yuxuanwu.bitememo.domain.ExchangeRateRepository
import com.yuxuanwu.bitememo.domain.ExportRepository
import com.yuxuanwu.bitememo.domain.ImageStore

class AppContainer(context: Context) {
    private val appContext = context.applicationContext
    val database = AppDatabase.get(appContext)
    val dao = database.dao()
    val imageStore = ImageStore(appContext)
    val backupRepository = BackupRepository(dao, imageStore)
    val exchangeRateRepository = ExchangeRateRepository(dao)
    val exportRepository = ExportRepository(appContext, dao, backupRepository, imageStore)
}
