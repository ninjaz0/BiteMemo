package com.yuxuanwu.bitememo

import com.yuxuanwu.bitememo.domain.WheelSpinPlanner
import org.junit.Assert.assertEquals
import org.junit.Test

class WheelSpinPlannerTest {
    @Test
    fun plannedRotationStopsSelectedIndexAtTopPointer() {
        val itemCount = 6

        repeat(itemCount) { index ->
            val plan = WheelSpinPlanner.plan(
                itemCount = itemCount,
                selectedIndex = index,
                currentRotationDegrees = 0f,
                randomUnit = 0.5
            )

            assertEquals(index, WheelSpinPlanner.indexAtRotation(itemCount, plan.targetRotationDegrees))
        }
    }

    @Test
    fun plannedRotationKeepsSelectedIndexUnderPointerWithJitterAndCurrentRotation() {
        val randomUnits = listOf(0.0, 0.2, 0.75, 0.99)

        randomUnits.forEach { randomUnit ->
            val plan = WheelSpinPlanner.plan(
                itemCount = 5,
                selectedIndex = 3,
                currentRotationDegrees = 127f,
                randomUnit = randomUnit
            )

            assertEquals(3, WheelSpinPlanner.indexAtRotation(5, plan.targetRotationDegrees))
        }
    }
}
