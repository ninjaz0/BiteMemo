package com.yuxuanwu.bitememo

import com.yuxuanwu.bitememo.data.MealRecordEntity
import com.yuxuanwu.bitememo.domain.StatisticsCalculator
import com.yuxuanwu.bitememo.domain.StatsPeriod
import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.LocalDate
import java.time.ZoneId

class StatisticsCalculatorTest {
    @Test
    fun summarizesMonthAmountsAndPendingRecords() {
        val zone = ZoneId.of("Asia/Shanghai")
        val juneFirst = LocalDate.of(2026, 6, 1).atStartOfDay(zone).toInstant().toEpochMilli()
        val records = listOf(
            MealRecordEntity(foodName = "火锅", wheelTitle = "大吃", wheelKindRaw = "feast", wheelId = "feast", optionId = "a", date = juneFirst, mealSlotRaw = "dinner", originalAmount = 100.0, convertedAmount = 100.0),
            MealRecordEntity(foodName = "食堂", wheelTitle = "eco", wheelKindRaw = "eco", wheelId = "eco", optionId = "b", date = juneFirst, mealSlotRaw = "lunch")
        )

        val summary = StatisticsCalculator.summarize(records, StatsPeriod.Month, juneFirst, zone)

        assertEquals(2, summary.count)
        assertEquals(100.0, summary.totalAmount, 0.0001)
        assertEquals(1, summary.ecoCount)
        assertEquals(1, summary.missingAmountCount)
        assertEquals("火锅", summary.mostFrequentFood)
    }
}
