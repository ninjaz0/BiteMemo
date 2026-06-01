package com.yuxuanwu.bitememo.domain

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

@Serializable
data class BackupPayload(
    val schemaVersion: Int = 1,
    val exportedAt: String,
    val wheels: List<BackupWheel>,
    val options: List<BackupWheelOption>,
    val records: List<BackupMealRecord>,
    val settings: BackupCurrencySettings,
    val rates: List<BackupExchangeRate>,
    val budgetRules: List<BackupBudgetRule> = emptyList()
)

@Serializable
data class BackupWheel(
    val id: String,
    val title: String,
    val kindRaw: String,
    val sortIndex: Int,
    val themeHex: String,
    val smartAvoidRepeats: Boolean,
    val avoidRepeatDays: Int,
    val createdAt: String,
    val updatedAt: String
)

@Serializable
data class BackupWheelOption(
    val id: String,
    @SerialName("wheelID") val wheelID: String,
    val title: String,
    val detail: String,
    val tags: List<String>,
    val defaultWeight: Double,
    val isEnabled: Boolean,
    val avoidRepeatDays: Int,
    val imageData: String? = null,
    val sortIndex: Int,
    val createdAt: String,
    val updatedAt: String
)

@Serializable
data class BackupMealRecord(
    val id: String,
    val foodName: String,
    val wheelTitle: String,
    val wheelKindRaw: String,
    @SerialName("wheelID") val wheelID: String? = null,
    @SerialName("optionID") val optionID: String? = null,
    val date: String,
    val mealSlotRaw: String,
    val originalAmount: Double? = null,
    val originalCurrency: String,
    val convertedAmount: Double? = null,
    val statisticsCurrency: String,
    val exchangeRate: Double? = null,
    val exchangeRateDate: String? = null,
    val exchangeRateSource: String? = null,
    val exchangeRateIsManual: Boolean,
    val note: String,
    val rating: Int,
    val tags: List<String>,
    val imageData: String? = null,
    val createdAt: String,
    val updatedAt: String
)

@Serializable
data class BackupCurrencySettings(
    val id: String = "settings",
    val defaultEntryCurrency: String,
    val statisticsCurrency: String,
    val favoriteCurrencies: List<String>,
    val autoUpdateRates: Boolean,
    val lastUpdatedAt: String? = null,
    val appLockEnabled: Boolean,
    val weeklyBudgetAmount: Double? = null,
    val monthlyBudgetAmount: Double? = null,
    val quarterlyBudgetAmount: Double? = null,
    val budgetAlertEnabled: Boolean,
    val budgetAlertThreshold: Double,
    val budgetAlertSentKeys: List<String>
)

@Serializable
data class BackupExchangeRate(
    val id: String,
    val baseCurrency: String,
    val targetCurrency: String,
    val rate: Double,
    val rateDate: String,
    val source: String,
    val isManual: Boolean,
    val fetchedAt: String
)

@Serializable
data class BackupBudgetRule(
    val id: String,
    val scopeRaw: String,
    val targetValue: String? = null,
    val monthlyLimitAmount: Double? = null,
    val limitAmount: Double? = null,
    val currency: String,
    val isEnabled: Boolean,
    val createdAt: String,
    val updatedAt: String
)
