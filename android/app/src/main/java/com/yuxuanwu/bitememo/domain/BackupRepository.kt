package com.yuxuanwu.bitememo.domain

import com.yuxuanwu.bitememo.data.AppDao
import com.yuxuanwu.bitememo.data.AppJson
import com.yuxuanwu.bitememo.data.BudgetRuleEntity
import com.yuxuanwu.bitememo.data.CurrencySettingsEntity
import com.yuxuanwu.bitememo.data.ExchangeRateSnapshotEntity
import com.yuxuanwu.bitememo.data.MealRecordEntity
import com.yuxuanwu.bitememo.data.WheelEntity
import com.yuxuanwu.bitememo.data.WheelOptionEntity
import com.yuxuanwu.bitememo.data.toJsonString
import com.yuxuanwu.bitememo.data.toStringList
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.encodeToString
import java.time.Instant

class BackupRepository(
    private val dao: AppDao,
    private val imageStore: ImageStore
) {
    suspend fun exportPayload(): BackupPayload {
        val settings = dao.getSettings() ?: CurrencySettingsEntity()
        return BackupPayload(
            exportedAt = iso(System.currentTimeMillis()),
            wheels = dao.getWheels().map { it.toBackup() },
            options = dao.getAllOptions().map { it.toBackup(imageStore) },
            records = dao.getRecords().map { it.toBackup(imageStore) },
            settings = settings.toBackup(),
            rates = dao.getRates().map { it.toBackup() },
            budgetRules = dao.getBudgetRules().map { it.toBackup() }
        )
    }

    suspend fun exportJson(): String = AppJson.encodeToString(exportPayload())

    suspend fun importJson(json: String, replaceAll: Boolean = false): BackupPayload {
        val payload = AppJson.decodeFromString<BackupPayload>(json)
        require(payload.schemaVersion == 1) { "Unsupported schemaVersion ${payload.schemaVersion}" }

        val wheels = payload.wheels.map { it.toEntity() }
        val options = payload.options.map { it.toEntity(imageStore) }
        val records = payload.records.map { it.toEntity(imageStore) }
        val settings = payload.settings.toEntity()
        val rates = payload.rates.map { it.toEntity() }
        val budgetRules = payload.budgetRules.map { it.toEntity() }

        if (replaceAll) {
            dao.replaceAll(wheels, options, records, settings, rates, budgetRules)
        } else {
            dao.upsertWheels(wheels)
            dao.upsertOptions(options)
            dao.upsertRecords(records)
            dao.upsertSettings(settings)
            dao.upsertRates(rates)
            dao.upsertBudgetRules(budgetRules)
        }
        return payload
    }

    private fun WheelEntity.toBackup() = BackupWheel(
        id = id,
        title = title,
        kindRaw = kindRaw,
        sortIndex = sortIndex,
        themeHex = themeHex,
        smartAvoidRepeats = smartAvoidRepeats,
        avoidRepeatDays = avoidRepeatDays,
        createdAt = iso(createdAt),
        updatedAt = iso(updatedAt)
    )

    private fun WheelOptionEntity.toBackup(imageStore: ImageStore) = BackupWheelOption(
        id = id,
        wheelID = wheelId,
        title = title,
        detail = detail,
        tags = tagsJson.toStringList(),
        defaultWeight = defaultWeight,
        isEnabled = isEnabled,
        avoidRepeatDays = avoidRepeatDays,
        imageData = imageStore.base64For(imagePath),
        sortIndex = sortIndex,
        createdAt = iso(createdAt),
        updatedAt = iso(updatedAt)
    )

    private fun MealRecordEntity.toBackup(imageStore: ImageStore) = BackupMealRecord(
        id = id,
        foodName = foodName,
        wheelTitle = wheelTitle,
        wheelKindRaw = wheelKindRaw,
        wheelID = wheelId,
        optionID = optionId,
        date = iso(date),
        mealSlotRaw = mealSlotRaw,
        originalAmount = originalAmount,
        originalCurrency = originalCurrency,
        convertedAmount = convertedAmount,
        statisticsCurrency = statisticsCurrency,
        exchangeRate = exchangeRate,
        exchangeRateDate = exchangeRateDate?.let(::iso),
        exchangeRateSource = exchangeRateSource,
        exchangeRateIsManual = exchangeRateIsManual,
        note = note,
        rating = rating,
        tags = tagsJson.toStringList(),
        imageData = imageStore.base64For(imagePath),
        createdAt = iso(createdAt),
        updatedAt = iso(updatedAt)
    )

    private fun CurrencySettingsEntity.toBackup() = BackupCurrencySettings(
        id = id,
        defaultEntryCurrency = defaultEntryCurrency,
        statisticsCurrency = statisticsCurrency,
        favoriteCurrencies = favoriteCurrenciesJson.toStringList(),
        autoUpdateRates = autoUpdateRates,
        lastUpdatedAt = lastUpdatedAt?.let(::iso),
        appLockEnabled = appLockEnabled,
        weeklyBudgetAmount = weeklyBudgetAmount,
        monthlyBudgetAmount = monthlyBudgetAmount,
        quarterlyBudgetAmount = quarterlyBudgetAmount,
        budgetAlertEnabled = budgetAlertEnabled,
        budgetAlertThreshold = budgetAlertThreshold,
        budgetAlertSentKeys = budgetAlertSentKeysJson.toStringList()
    )

    private fun ExchangeRateSnapshotEntity.toBackup() = BackupExchangeRate(
        id = id,
        baseCurrency = baseCurrency,
        targetCurrency = targetCurrency,
        rate = rate,
        rateDate = iso(rateDate),
        source = source,
        isManual = isManual,
        fetchedAt = iso(fetchedAt)
    )

    private fun BudgetRuleEntity.toBackup() = BackupBudgetRule(
        id = id,
        scopeRaw = scopeRaw,
        targetValue = targetValue,
        monthlyLimitAmount = limitAmount,
        limitAmount = limitAmount,
        currency = currency,
        isEnabled = isEnabled,
        createdAt = iso(createdAt),
        updatedAt = iso(updatedAt)
    )

    private fun BackupWheel.toEntity() = WheelEntity(
        id = id,
        title = title,
        kindRaw = kindRaw,
        sortIndex = sortIndex,
        themeHex = themeHex,
        smartAvoidRepeats = smartAvoidRepeats,
        avoidRepeatDays = avoidRepeatDays,
        createdAt = millis(createdAt),
        updatedAt = millis(updatedAt)
    )

    private fun BackupWheelOption.toEntity(imageStore: ImageStore) = WheelOptionEntity(
        id = id,
        wheelId = wheelID,
        title = title,
        detail = detail,
        tagsJson = tags.toJsonString(),
        defaultWeight = defaultWeight,
        isEnabled = isEnabled,
        avoidRepeatDays = avoidRepeatDays,
        imagePath = imageStore.saveBase64(imageData, "option_$id"),
        sortIndex = sortIndex,
        createdAt = millis(createdAt),
        updatedAt = millis(updatedAt)
    )

    private fun BackupMealRecord.toEntity(imageStore: ImageStore) = MealRecordEntity(
        id = id,
        foodName = foodName,
        wheelTitle = wheelTitle,
        wheelKindRaw = wheelKindRaw,
        wheelId = wheelID,
        optionId = optionID,
        date = millis(date),
        mealSlotRaw = mealSlotRaw,
        originalAmount = originalAmount,
        originalCurrency = originalCurrency,
        convertedAmount = convertedAmount,
        statisticsCurrency = statisticsCurrency,
        exchangeRate = exchangeRate,
        exchangeRateDate = exchangeRateDate?.let(::millis),
        exchangeRateSource = exchangeRateSource,
        exchangeRateIsManual = exchangeRateIsManual,
        note = note,
        rating = rating,
        tagsJson = tags.toJsonString(),
        imagePath = imageStore.saveBase64(imageData, "record_$id"),
        createdAt = millis(createdAt),
        updatedAt = millis(updatedAt)
    )

    private fun BackupCurrencySettings.toEntity() = CurrencySettingsEntity(
        id = id,
        defaultEntryCurrency = defaultEntryCurrency,
        statisticsCurrency = statisticsCurrency,
        favoriteCurrenciesJson = favoriteCurrencies.toJsonString(),
        autoUpdateRates = autoUpdateRates,
        lastUpdatedAt = lastUpdatedAt?.let(::millis),
        appLockEnabled = appLockEnabled,
        weeklyBudgetAmount = weeklyBudgetAmount,
        monthlyBudgetAmount = monthlyBudgetAmount,
        quarterlyBudgetAmount = quarterlyBudgetAmount,
        budgetAlertEnabled = budgetAlertEnabled,
        budgetAlertThreshold = budgetAlertThreshold,
        budgetAlertSentKeysJson = budgetAlertSentKeys.toJsonString()
    )

    private fun BackupExchangeRate.toEntity() = ExchangeRateSnapshotEntity(
        id = id,
        baseCurrency = baseCurrency,
        targetCurrency = targetCurrency,
        rate = rate,
        rateDate = millis(rateDate),
        source = source,
        isManual = isManual,
        fetchedAt = millis(fetchedAt)
    )

    private fun BackupBudgetRule.toEntity() = BudgetRuleEntity(
        id = id,
        scopeRaw = scopeRaw,
        targetValue = targetValue,
        limitAmount = limitAmount ?: monthlyLimitAmount ?: 0.0,
        currency = currency,
        isEnabled = isEnabled,
        createdAt = millis(createdAt),
        updatedAt = millis(updatedAt)
    )

    private fun iso(millis: Long): String = Instant.ofEpochMilli(millis).toString()
    private fun millis(iso: String): Long = Instant.parse(iso).toEpochMilli()
}
