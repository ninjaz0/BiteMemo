package com.yuxuanwu.bitememo.system

import android.content.Intent

object DeepLinks {
    const val WHEEL = "wheel"
    const val STATS = "stats"
    const val HISTORY = "history"
    const val SETTINGS = "settings"

    fun routeFor(intent: Intent?): String {
        return when (intent?.data?.host) {
            "stats" -> STATS
            "history" -> HISTORY
            "spin", "wheel" -> WHEEL
            else -> WHEEL
        }
    }
}
