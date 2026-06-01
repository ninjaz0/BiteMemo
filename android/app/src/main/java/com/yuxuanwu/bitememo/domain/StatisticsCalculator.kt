package com.yuxuanwu.bitememo.domain

import com.yuxuanwu.bitememo.data.MealRecordEntity
import java.time.Instant
import java.time.ZoneId

data class StatisticsSummary(
    val period: PeriodRange,
    val count: Int,
    val totalAmount: Double,
    val averageAmount: Double,
    val mostFrequentFood: String?,
    val ecoCount: Int,
    val missingAmountCount: Int,
    val missingRateCount: Int,
    val currencyDistribution: Map<String, Int>,
    val previousTotalAmount: Double,
    val previousDelta: Double,
    val trend: List<TrendPoint>
)

data class TrendPoint(
    val label: String,
    val amount: Double,
    val count: Int
)

data class BudgetStatus(
    val label: String,
    val limit: Double,
    val spent: Double,
    val currency: String,
    val ratio: Double,
    val isOverLimit: Boolean
)

object StatisticsCalculator {
    fun summarize(
        records: List<MealRecordEntity>,
        period: StatsPeriod,
        nowMillis: Long = System.currentTimeMillis(),
        zoneId: ZoneId = ZoneId.systemDefault()
    ): StatisticsSummary {
        val range = period.range(nowMillis, zoneId)
        return summarize(records, range, period, zoneId)
    }

    fun summarize(
        records: List<MealRecordEntity>,
        range: PeriodRange,
        period: StatsPeriod = StatsPeriod.Custom,
        zoneId: ZoneId = ZoneId.systemDefault()
    ): StatisticsSummary {
        val scoped = records.filter { range.contains(it.date) }
        val amounts = scoped.mapNotNull { it.convertedAmount }
        val total = amounts.sum()
        val previousRange = previousRange(range, period)
        val previousTotal = records
            .filter { previousRange.contains(it.date) }
            .mapNotNull { it.convertedAmount }
            .sum()
        val previousDelta = if (previousTotal == 0.0) 0.0 else (total - previousTotal) / previousTotal
        return StatisticsSummary(
            period = range,
            count = scoped.size,
            totalAmount = total,
            averageAmount = if (amounts.isEmpty()) 0.0 else total / amounts.size,
            mostFrequentFood = scoped.groupingBy { it.foodName }.eachCount().maxByOrNull { it.value }?.key,
            ecoCount = scoped.count { it.wheelKindRaw == WheelKind.Eco.raw || it.wheelTitle.equals("eco", true) },
            missingAmountCount = scoped.count { it.originalAmount == null },
            missingRateCount = scoped.count { it.originalAmount != null && it.originalCurrency != it.statisticsCurrency && it.exchangeRate == null },
            currencyDistribution = scoped.groupingBy { it.originalCurrency }.eachCount(),
            previousTotalAmount = previousTotal,
            previousDelta = previousDelta,
            trend = trend(scoped, period, zoneId)
        )
    }

    fun budgetStatus(label: String, limit: Double?, spent: Double, currency: String): BudgetStatus? {
        if (limit == null || limit <= 0.0) return null
        val ratio = spent / limit
        return BudgetStatus(label, limit, spent, currency, ratio, ratio >= 1.0)
    }

    private fun previousRange(range: PeriodRange, period: StatsPeriod): PeriodRange {
        if (period == StatsPeriod.All) return PeriodRange(Long.MIN_VALUE, range.startMillis - 1, "上一期")
        val length = range.endMillis - range.startMillis + 1
        return PeriodRange(range.startMillis - length, range.startMillis - 1, "上一期")
    }

    private fun trend(records: List<MealRecordEntity>, period: StatsPeriod, zoneId: ZoneId): List<TrendPoint> {
        val grouped = records.groupBy { record ->
            val date = Instant.ofEpochMilli(record.date).atZone(zoneId).toLocalDate()
            when (period) {
                StatsPeriod.Day, StatsPeriod.Week, StatsPeriod.Month, StatsPeriod.Custom -> "${date.monthValue}/${date.dayOfMonth}"
                StatsPeriod.Year, StatsPeriod.All -> "${date.year}/${date.monthValue}"
            }
        }
        return grouped.entries
            .sortedBy { it.key }
            .map { (label, values) ->
                TrendPoint(label, values.mapNotNull { it.convertedAmount }.sum(), values.size)
            }
    }
}
