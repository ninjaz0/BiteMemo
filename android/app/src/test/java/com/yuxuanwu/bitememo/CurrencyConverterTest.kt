package com.yuxuanwu.bitememo

import com.yuxuanwu.bitememo.data.ExchangeRateSnapshotEntity
import com.yuxuanwu.bitememo.domain.CurrencyConverter
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class CurrencyConverterTest {
    @Test
    fun manualRateWinsOverAutomaticRate() {
        val rates = listOf(
            ExchangeRateSnapshotEntity(baseCurrency = "USD", targetCurrency = "CNY", rate = 7.0, rateDate = 1, source = "Frankfurter"),
            ExchangeRateSnapshotEntity(baseCurrency = "USD", targetCurrency = "CNY", rate = 7.2, rateDate = 2, source = "手动", isManual = true)
        )

        val result = CurrencyConverter.convert(10.0, "USD", "CNY", rates)

        assertEquals(72.0, result?.amount ?: 0.0, 0.0001)
        assertTrue(result?.isManual == true)
    }

    @Test
    fun reverseRateCanBeUsed() {
        val rates = listOf(
            ExchangeRateSnapshotEntity(baseCurrency = "CNY", targetCurrency = "USD", rate = 0.14, rateDate = 1, source = "Frankfurter")
        )

        val result = CurrencyConverter.convert(14.0, "USD", "CNY", rates)

        assertEquals(100.0, result?.amount ?: 0.0, 0.0001)
    }
}
