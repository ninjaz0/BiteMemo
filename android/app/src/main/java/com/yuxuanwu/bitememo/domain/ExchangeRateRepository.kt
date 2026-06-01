package com.yuxuanwu.bitememo.domain

import com.yuxuanwu.bitememo.data.AppDao
import com.yuxuanwu.bitememo.data.AppJson
import com.yuxuanwu.bitememo.data.CurrencySettingsEntity
import com.yuxuanwu.bitememo.data.ExchangeRateSnapshotEntity
import com.yuxuanwu.bitememo.data.toStringList
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.Serializable
import okhttp3.OkHttpClient
import okhttp3.Request
import java.time.LocalDate
import java.time.ZoneOffset

class ExchangeRateRepository(
    private val dao: AppDao,
    private val client: OkHttpClient = OkHttpClient()
) {
    suspend fun refreshIfNeeded(force: Boolean = false): Result<Int> = runCatching {
        val settings = dao.getSettings() ?: CurrencySettingsEntity()
        val stale = settings.lastUpdatedAt == null ||
            System.currentTimeMillis() - settings.lastUpdatedAt > 24L * 60L * 60L * 1000L
        if (!force && (!settings.autoUpdateRates || !stale)) return@runCatching 0

        val records = dao.getRecords()
        val currencies = (settings.favoriteCurrenciesJson.toStringList() +
            records.map { it.originalCurrency } +
            records.map { it.statisticsCurrency } +
            settings.statisticsCurrency +
            settings.defaultEntryCurrency)
            .map { it.uppercase() }
            .filter { it in supportedCurrencies }
            .distinct()

        var inserted = 0
        for (base in currencies) {
            val targets = currencies.filter { it != base }
            if (targets.isEmpty()) continue
            val response = fetchLatest(base, targets)
            val rateDate = LocalDate.parse(response.date).atStartOfDay().toInstant(ZoneOffset.UTC).toEpochMilli()
            val now = System.currentTimeMillis()
            val rates = response.rates.map { (target, rate) ->
                ExchangeRateSnapshotEntity(
                    baseCurrency = response.base.uppercase(),
                    targetCurrency = target.uppercase(),
                    rate = rate,
                    rateDate = rateDate,
                    source = "Frankfurter",
                    isManual = false,
                    fetchedAt = now
                )
            }
            dao.upsertRates(rates)
            inserted += rates.size
        }
        dao.upsertSettings(settings.copy(lastUpdatedAt = System.currentTimeMillis()))
        inserted
    }

    private suspend fun fetchLatest(base: String, targets: List<String>): FrankfurterResponse = withContext(Dispatchers.IO) {
        val url = "https://api.frankfurter.app/latest?from=$base&to=${targets.joinToString(",")}"
        val request = Request.Builder().url(url).get().build()
        client.newCall(request).execute().use { response ->
            if (!response.isSuccessful) error("Frankfurter ${response.code}")
            val body = response.body.string()
            AppJson.decodeFromString<FrankfurterResponse>(body)
        }
    }
}

@Serializable
data class FrankfurterResponse(
    val amount: Double = 1.0,
    val base: String,
    val date: String,
    val rates: Map<String, Double>
)
