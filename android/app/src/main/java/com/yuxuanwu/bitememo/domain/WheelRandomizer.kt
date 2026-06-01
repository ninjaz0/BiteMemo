package com.yuxuanwu.bitememo.domain

import com.yuxuanwu.bitememo.data.MealRecordEntity
import com.yuxuanwu.bitememo.data.WheelEntity
import com.yuxuanwu.bitememo.data.WheelOptionEntity
import kotlin.math.max
import kotlin.random.Random

data class RandomChoice(
    val option: WheelOptionEntity,
    val candidateCount: Int,
    val recentSuppressedCount: Int
)

object WheelRandomizer {
    fun pick(
        wheel: WheelEntity,
        options: List<WheelOptionEntity>,
        records: List<MealRecordEntity>,
        nowMillis: Long = System.currentTimeMillis(),
        randomUnit: Double = Random.nextDouble()
    ): RandomChoice? {
        val enabled = options
            .filter { it.isEnabled && it.title.isNotBlank() }
            .sortedBy { it.sortIndex }
        if (enabled.isEmpty()) return null

        val recentFiltered = if (wheel.smartAvoidRepeats) {
            enabled.filterNot { option -> wasRecentlyEaten(option, records, wheel.avoidRepeatDays, nowMillis) }
        } else {
            enabled
        }
        val candidates = recentFiltered.ifEmpty { enabled }
        val suppressed = enabled.size - recentFiltered.size
        val totalWeight = candidates.sumOf { max(0.1, it.defaultWeight) }
        val target = randomUnit.coerceIn(0.0, 0.999999) * totalWeight
        var running = 0.0
        val picked = candidates.firstOrNull {
            running += max(0.1, it.defaultWeight)
            running >= target
        } ?: candidates.last()
        return RandomChoice(picked, candidates.size, suppressed)
    }

    private fun wasRecentlyEaten(
        option: WheelOptionEntity,
        records: List<MealRecordEntity>,
        wheelAvoidDays: Int,
        nowMillis: Long
    ): Boolean {
        val avoidDays = if (option.avoidRepeatDays > 0) option.avoidRepeatDays else wheelAvoidDays
        if (avoidDays <= 0) return false
        val cutoff = nowMillis - avoidDays * 24L * 60L * 60L * 1000L
        return records.any { record ->
            record.date >= cutoff &&
                (record.optionId == option.id || record.foodName.equals(option.title, ignoreCase = true))
        }
    }
}
