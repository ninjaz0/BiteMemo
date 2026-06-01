package com.yuxuanwu.bitememo

import com.yuxuanwu.bitememo.data.AppJson
import com.yuxuanwu.bitememo.domain.BackupCurrencySettings
import com.yuxuanwu.bitememo.domain.BackupPayload
import com.yuxuanwu.bitememo.domain.BackupWheel
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import org.junit.Assert.assertEquals
import org.junit.Test

class BackupSerializationTest {
    @Test
    fun payloadRoundTripsWithIosFieldNames() {
        val now = "2026-06-01T00:00:00Z"
        val payload = BackupPayload(
            exportedAt = now,
            wheels = listOf(
                BackupWheel("feast", "大吃", "feast", 0, "#E8664A", true, 3, now, now)
            ),
            options = emptyList(),
            records = emptyList(),
            settings = BackupCurrencySettings(
                defaultEntryCurrency = "CNY",
                statisticsCurrency = "CNY",
                favoriteCurrencies = listOf("CNY", "USD"),
                autoUpdateRates = true,
                appLockEnabled = false,
                budgetAlertEnabled = true,
                budgetAlertThreshold = 0.8,
                budgetAlertSentKeys = emptyList()
            ),
            rates = emptyList(),
            budgetRules = emptyList()
        )

        val json = AppJson.encodeToString(payload)
        val decoded = AppJson.decodeFromString<BackupPayload>(json)

        assertEquals(1, decoded.schemaVersion)
        assertEquals("feast", decoded.wheels.first().id)
        assertEquals("CNY", decoded.settings.statisticsCurrency)
    }
}
