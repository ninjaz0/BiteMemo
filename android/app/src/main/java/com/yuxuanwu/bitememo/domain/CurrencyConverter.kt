package com.yuxuanwu.bitememo.domain

import com.yuxuanwu.bitememo.data.ExchangeRateSnapshotEntity

data class ConversionResult(
    val amount: Double,
    val rate: Double,
    val rateDate: Long,
    val source: String,
    val isManual: Boolean
)

object CurrencyConverter {
    fun convert(
        amount: Double,
        from: String,
        to: String,
        rates: List<ExchangeRateSnapshotEntity>
    ): ConversionResult? {
        val source = from.uppercase()
        val target = to.uppercase()
        if (source == target) {
            val now = System.currentTimeMillis()
            return ConversionResult(amount, 1.0, now, "same-currency", false)
        }
        val directManual = latest(rates, source, target, manual = true)
        if (directManual != null) return directManual.toResult(amount, invert = false)

        val reverseManual = latest(rates, target, source, manual = true)
        if (reverseManual != null) return reverseManual.toResult(amount, invert = true)

        val direct = latest(rates, source, target, manual = false)
        if (direct != null) return direct.toResult(amount, invert = false)

        val reverse = latest(rates, target, source, manual = false)
        if (reverse != null) return reverse.toResult(amount, invert = true)

        return null
    }

    private fun latest(
        rates: List<ExchangeRateSnapshotEntity>,
        base: String,
        target: String,
        manual: Boolean
    ): ExchangeRateSnapshotEntity? {
        return rates
            .filter { it.baseCurrency == base && it.targetCurrency == target && it.isManual == manual }
            .maxWithOrNull(compareBy<ExchangeRateSnapshotEntity> { it.rateDate }.thenBy { it.fetchedAt })
    }

    private fun ExchangeRateSnapshotEntity.toResult(amount: Double, invert: Boolean): ConversionResult {
        val effectiveRate = if (invert) 1.0 / rate else rate
        return ConversionResult(
            amount = amount * effectiveRate,
            rate = effectiveRate,
            rateDate = rateDate,
            source = source,
            isManual = isManual
        )
    }
}
