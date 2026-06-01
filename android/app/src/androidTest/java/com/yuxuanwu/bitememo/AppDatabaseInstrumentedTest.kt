package com.yuxuanwu.bitememo

import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.yuxuanwu.bitememo.data.AppDatabase
import com.yuxuanwu.bitememo.data.MealRecordEntity
import com.yuxuanwu.bitememo.domain.SeedData
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class AppDatabaseInstrumentedTest {
    private val database = Room.inMemoryDatabaseBuilder(
        ApplicationProvider.getApplicationContext(),
        AppDatabase::class.java
    ).allowMainThreadQueries().build()
    private val dao = database.dao()

    @After
    fun tearDown() {
        database.close()
    }

    @Test
    fun seedDataCreatesDefaultWheelsAndOptions() = runBlocking {
        SeedData.ensureSeeded(dao)

        val wheels = dao.getWheels()
        val options = dao.getAllOptions()

        assertEquals(listOf("大吃", "正常", "eco"), wheels.map { it.title })
        assertEquals(18, options.size)
        assertTrue(options.all { it.isEnabled })
    }

    @Test
    fun recordRoundTripKeepsCurrencySnapshotFields() = runBlocking {
        val record = MealRecordEntity(
            id = "record-1",
            foodName = "麻辣烫",
            wheelTitle = "正常",
            wheelKindRaw = "normal",
            wheelId = "normal",
            optionId = "normal-3",
            date = 1_780_000_000_000,
            mealSlotRaw = "lunch",
            originalAmount = 22.5,
            originalCurrency = "CNY",
            convertedAmount = 22.5,
            statisticsCurrency = "CNY",
            exchangeRate = 1.0,
            exchangeRateSource = "same-currency"
        )

        dao.upsertRecord(record)
        val loaded = dao.getRecord("record-1")

        assertEquals("麻辣烫", loaded?.foodName)
        assertEquals(22.5, loaded?.convertedAmount ?: 0.0, 0.0001)
        assertEquals("same-currency", loaded?.exchangeRateSource)
    }
}
