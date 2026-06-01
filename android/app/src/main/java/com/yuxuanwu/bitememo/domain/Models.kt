package com.yuxuanwu.bitememo.domain

import com.yuxuanwu.bitememo.data.MealRecordEntity
import kotlinx.serialization.decodeFromString
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.Locale

enum class WheelKind(val raw: String, val displayName: String) {
    Feast("feast", "大吃"),
    Normal("normal", "正常"),
    Eco("eco", "eco"),
    Custom("custom", "自定义");

    companion object {
        fun fromRaw(raw: String?): WheelKind = entries.firstOrNull { it.raw == raw } ?: Custom
    }
}

enum class MealSlot(val raw: String, val displayName: String) {
    Breakfast("breakfast", "早餐"),
    Lunch("lunch", "午餐"),
    Dinner("dinner", "晚餐"),
    Snack("snack", "加餐");

    companion object {
        fun fromRaw(raw: String?): MealSlot = entries.firstOrNull { it.raw == raw } ?: Snack

        fun current(zoneId: ZoneId = ZoneId.systemDefault()): MealSlot {
            val hour = Instant.now().atZone(zoneId).hour
            return when (hour) {
                in 5..10 -> Breakfast
                in 11..15 -> Lunch
                in 16..21 -> Dinner
                else -> Snack
            }
        }
    }
}

enum class StatsPeriod(val displayName: String) {
    Day("日"),
    Week("周"),
    Month("月"),
    Year("年"),
    Custom("自定义"),
    All("全部")
}

data class PeriodRange(
    val startMillis: Long,
    val endMillis: Long,
    val label: String
) {
    fun contains(millis: Long): Boolean = millis in startMillis..endMillis
}

fun StatsPeriod.range(nowMillis: Long = System.currentTimeMillis(), zoneId: ZoneId = ZoneId.systemDefault()): PeriodRange {
    val now = Instant.ofEpochMilli(nowMillis).atZone(zoneId)
    val startDate = when (this) {
        StatsPeriod.Day -> now.toLocalDate()
        StatsPeriod.Week -> now.toLocalDate().minusDays((now.dayOfWeek.value - 1).toLong())
        StatsPeriod.Month -> now.toLocalDate().withDayOfMonth(1)
        StatsPeriod.Year -> now.toLocalDate().withDayOfYear(1)
        StatsPeriod.Custom -> now.toLocalDate().withDayOfMonth(1)
        StatsPeriod.All -> LocalDate.of(1970, 1, 1)
    }
    val endDate = when (this) {
        StatsPeriod.Day -> startDate.plusDays(1)
        StatsPeriod.Week -> startDate.plusWeeks(1)
        StatsPeriod.Month -> startDate.plusMonths(1)
        StatsPeriod.Year -> startDate.plusYears(1)
        StatsPeriod.Custom -> startDate.plusMonths(1)
        StatsPeriod.All -> LocalDate.of(3000, 1, 1)
    }
    val startMillis = startDate.atStartOfDay(zoneId).toInstant().toEpochMilli()
    val endMillis = endDate.atStartOfDay(zoneId).toInstant().toEpochMilli() - 1
    return PeriodRange(startMillis, endMillis, displayName)
}

val supportedCurrencies = listOf("CNY", "USD", "JPY", "EUR", "GBP", "HKD", "AUD", "CAD", "SGD", "KRW", "THB", "MYR")

fun formatCurrency(amount: Double?, currency: String): String {
    if (amount == null) return "待补"
    return "%s %.2f".format(Locale.US, currency, amount)
}

fun parseAmount(value: String): Double? {
    val normalized = value.trim()
        .replace("，", ".")
        .replace("。", ".")
        .replace(",", "")
    return normalized.toDoubleOrNull()?.takeIf { it >= 0.0 }
}

fun MealRecordEntity.normalizedTags(): Set<String> {
    val tags = runCatching {
        com.yuxuanwu.bitememo.data.AppJson.decodeFromString<List<String>>(tagsJson)
    }.getOrDefault(emptyList())
    return tags.map { it.trim() }.filter { it.isNotEmpty() }.toSet()
}
