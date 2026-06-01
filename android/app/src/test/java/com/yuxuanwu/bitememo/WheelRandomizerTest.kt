package com.yuxuanwu.bitememo

import com.yuxuanwu.bitememo.data.MealRecordEntity
import com.yuxuanwu.bitememo.data.WheelEntity
import com.yuxuanwu.bitememo.data.WheelOptionEntity
import com.yuxuanwu.bitememo.domain.WheelRandomizer
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class WheelRandomizerTest {
    @Test
    fun weightedPickUsesWeights() {
        val wheel = WheelEntity(id = "normal", title = "正常", kindRaw = "normal", sortIndex = 0, themeHex = "#000000")
        val options = listOf(
            WheelOptionEntity(id = "a", wheelId = "normal", title = "A", defaultWeight = 1.0, sortIndex = 0),
            WheelOptionEntity(id = "b", wheelId = "normal", title = "B", defaultWeight = 9.0, sortIndex = 1)
        )

        val picked = WheelRandomizer.pick(wheel, options, emptyList(), randomUnit = 0.95)

        assertEquals("b", picked?.option?.id)
    }

    @Test
    fun recentOptionIsAvoidedWhenPossible() {
        val now = 1_700_000_000_000
        val wheel = WheelEntity(id = "normal", title = "正常", kindRaw = "normal", sortIndex = 0, themeHex = "#000000", avoidRepeatDays = 3)
        val options = listOf(
            WheelOptionEntity(id = "a", wheelId = "normal", title = "A", sortIndex = 0),
            WheelOptionEntity(id = "b", wheelId = "normal", title = "B", sortIndex = 1)
        )
        val records = listOf(
            MealRecordEntity(foodName = "A", wheelTitle = "正常", wheelKindRaw = "normal", wheelId = "normal", optionId = "a", date = now, mealSlotRaw = "lunch")
        )

        val picked = WheelRandomizer.pick(wheel, options, records, nowMillis = now, randomUnit = 0.0)

        assertNotEquals("a", picked?.option?.id)
        assertEquals(1, picked?.recentSuppressedCount)
    }
}
