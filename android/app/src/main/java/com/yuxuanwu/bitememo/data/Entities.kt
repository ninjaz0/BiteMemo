package com.yuxuanwu.bitememo.data

import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(tableName = "wheels")
data class WheelEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val title: String,
    val kindRaw: String,
    val sortIndex: Int,
    val themeHex: String,
    val smartAvoidRepeats: Boolean = true,
    val avoidRepeatDays: Int = 3,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
)

@Entity(
    tableName = "wheel_options",
    indices = [Index("wheelId"), Index(value = ["wheelId", "title"], unique = false)]
)
data class WheelOptionEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val wheelId: String,
    val title: String,
    val detail: String = "",
    val tagsJson: String = "[]",
    val defaultWeight: Double = 1.0,
    val isEnabled: Boolean = true,
    val avoidRepeatDays: Int = 0,
    val imagePath: String? = null,
    val sortIndex: Int,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
)

@Entity(
    tableName = "meal_records",
    indices = [
        Index("date"),
        Index("wheelId"),
        Index("optionId"),
        Index("originalCurrency"),
        Index("statisticsCurrency")
    ]
)
data class MealRecordEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val foodName: String,
    val wheelTitle: String,
    val wheelKindRaw: String,
    val wheelId: String?,
    val optionId: String?,
    val date: Long,
    val mealSlotRaw: String,
    val originalAmount: Double? = null,
    val originalCurrency: String = "CNY",
    val convertedAmount: Double? = null,
    val statisticsCurrency: String = "CNY",
    val exchangeRate: Double? = null,
    val exchangeRateDate: Long? = null,
    val exchangeRateSource: String? = null,
    val exchangeRateIsManual: Boolean = false,
    val note: String = "",
    val rating: Int = 0,
    val tagsJson: String = "[]",
    val imagePath: String? = null,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
)

@Entity(tableName = "currency_settings")
data class CurrencySettingsEntity(
    @PrimaryKey val id: String = "settings",
    val defaultEntryCurrency: String = "CNY",
    val statisticsCurrency: String = "CNY",
    val favoriteCurrenciesJson: String = "[\"CNY\",\"USD\",\"JPY\",\"EUR\",\"GBP\"]",
    val autoUpdateRates: Boolean = true,
    val lastUpdatedAt: Long? = null,
    val appLockEnabled: Boolean = false,
    val weeklyBudgetAmount: Double? = null,
    val monthlyBudgetAmount: Double? = null,
    val quarterlyBudgetAmount: Double? = null,
    val budgetAlertEnabled: Boolean = true,
    val budgetAlertThreshold: Double = 0.8,
    val budgetAlertSentKeysJson: String = "[]"
)

@Entity(
    tableName = "exchange_rate_snapshots",
    indices = [
        Index(value = ["baseCurrency", "targetCurrency", "rateDate", "isManual"]),
        Index("fetchedAt")
    ]
)
data class ExchangeRateSnapshotEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val baseCurrency: String,
    val targetCurrency: String,
    val rate: Double,
    val rateDate: Long,
    val source: String,
    val isManual: Boolean = false,
    val fetchedAt: Long = System.currentTimeMillis()
)

@Entity(
    tableName = "budget_rules",
    indices = [Index("scopeRaw"), Index("targetValue"), Index("currency")]
)
data class BudgetRuleEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val scopeRaw: String,
    val targetValue: String? = null,
    val limitAmount: Double,
    val currency: String = "CNY",
    val isEnabled: Boolean = true,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
)
