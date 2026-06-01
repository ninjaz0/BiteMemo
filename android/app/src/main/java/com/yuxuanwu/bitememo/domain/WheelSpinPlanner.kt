package com.yuxuanwu.bitememo.domain

import kotlin.math.floor
import kotlin.math.max
import kotlin.random.Random

data class SpinPlan(
    val selectedIndex: Int,
    val targetRotationDegrees: Float,
    val durationMillis: Int
)

object WheelSpinPlanner {
    private const val POINTER_ANGLE_DEGREES = 270.0

    fun plan(
        itemCount: Int,
        selectedIndex: Int,
        currentRotationDegrees: Float = 0f,
        randomUnit: Double = Random.nextDouble()
    ): SpinPlan {
        val safeCount = max(1, itemCount)
        val clampedIndex = selectedIndex.coerceIn(0, safeCount - 1)
        val segment = 360.0 / safeCount
        val center = clampedIndex * segment + segment / 2.0
        val jitter = (randomUnit.coerceIn(0.0, 1.0) - 0.5) * segment * 0.55
        val desiredStop = center + jitter
        val normalizedCurrent = normalizeDegrees(currentRotationDegrees.toDouble())
        val extraSpins = 5.0 + floor(randomUnit * 3.0)
        val delta = extraSpins * 360.0 + normalizeDegrees(POINTER_ANGLE_DEGREES - desiredStop - normalizedCurrent)
        return SpinPlan(
            selectedIndex = clampedIndex,
            targetRotationDegrees = (currentRotationDegrees + delta).toFloat(),
            durationMillis = 2800 + (randomUnit * 500).toInt()
        )
    }

    fun indexAtRotation(itemCount: Int, rotationDegrees: Float): Int {
        val safeCount = max(1, itemCount)
        val segment = 360f / safeCount
        val normalized = normalizeDegrees(POINTER_ANGLE_DEGREES - rotationDegrees.toDouble()).toFloat()
        return floor(normalized / segment).toInt().coerceIn(0, safeCount - 1)
    }

    private fun normalizeDegrees(degrees: Double): Double {
        return ((degrees % 360.0) + 360.0) % 360.0
    }
}
