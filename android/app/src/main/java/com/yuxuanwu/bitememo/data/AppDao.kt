package com.yuxuanwu.bitememo.data

import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import androidx.room.Update
import androidx.room.Upsert
import kotlinx.coroutines.flow.Flow

@Dao
interface AppDao {
    @Query("SELECT * FROM wheels ORDER BY sortIndex ASC, createdAt ASC")
    fun observeWheels(): Flow<List<WheelEntity>>

    @Query("SELECT * FROM wheels ORDER BY sortIndex ASC, createdAt ASC")
    suspend fun getWheels(): List<WheelEntity>

    @Query("SELECT * FROM wheels WHERE id = :id LIMIT 1")
    suspend fun getWheel(id: String): WheelEntity?

    @Query("SELECT * FROM wheel_options WHERE wheelId = :wheelId ORDER BY sortIndex ASC, createdAt ASC")
    fun observeOptionsForWheel(wheelId: String): Flow<List<WheelOptionEntity>>

    @Query("SELECT * FROM wheel_options WHERE wheelId = :wheelId ORDER BY sortIndex ASC, createdAt ASC")
    suspend fun getOptionsForWheel(wheelId: String): List<WheelOptionEntity>

    @Query("SELECT * FROM wheel_options ORDER BY wheelId ASC, sortIndex ASC")
    suspend fun getAllOptions(): List<WheelOptionEntity>

    @Query("SELECT * FROM wheel_options WHERE id = :id LIMIT 1")
    suspend fun getOption(id: String): WheelOptionEntity?

    @Query("SELECT * FROM meal_records ORDER BY date DESC, createdAt DESC")
    fun observeRecords(): Flow<List<MealRecordEntity>>

    @Query("SELECT * FROM meal_records ORDER BY date DESC, createdAt DESC")
    suspend fun getRecords(): List<MealRecordEntity>

    @Query("SELECT * FROM meal_records WHERE id = :id LIMIT 1")
    suspend fun getRecord(id: String): MealRecordEntity?

    @Query("SELECT * FROM meal_records WHERE date >= :fromMillis ORDER BY date DESC")
    suspend fun getRecordsSince(fromMillis: Long): List<MealRecordEntity>

    @Query("SELECT * FROM meal_records WHERE date BETWEEN :startMillis AND :endMillis ORDER BY date DESC")
    suspend fun getRecordsBetween(startMillis: Long, endMillis: Long): List<MealRecordEntity>

    @Query("SELECT * FROM meal_records WHERE originalAmount IS NULL ORDER BY date DESC")
    suspend fun getPendingAmountRecords(): List<MealRecordEntity>

    @Query("SELECT * FROM currency_settings WHERE id = 'settings' LIMIT 1")
    fun observeSettings(): Flow<CurrencySettingsEntity?>

    @Query("SELECT * FROM currency_settings WHERE id = 'settings' LIMIT 1")
    suspend fun getSettings(): CurrencySettingsEntity?

    @Query("SELECT * FROM exchange_rate_snapshots ORDER BY rateDate DESC, fetchedAt DESC")
    fun observeRates(): Flow<List<ExchangeRateSnapshotEntity>>

    @Query("SELECT * FROM exchange_rate_snapshots ORDER BY rateDate DESC, fetchedAt DESC")
    suspend fun getRates(): List<ExchangeRateSnapshotEntity>

    @Query(
        """
        SELECT * FROM exchange_rate_snapshots
        WHERE baseCurrency = :base AND targetCurrency = :target
        ORDER BY isManual DESC, rateDate DESC, fetchedAt DESC
        LIMIT 1
        """
    )
    suspend fun latestRate(base: String, target: String): ExchangeRateSnapshotEntity?

    @Query("SELECT * FROM budget_rules ORDER BY createdAt ASC")
    fun observeBudgetRules(): Flow<List<BudgetRuleEntity>>

    @Query("SELECT * FROM budget_rules ORDER BY createdAt ASC")
    suspend fun getBudgetRules(): List<BudgetRuleEntity>

    @Upsert suspend fun upsertWheel(wheel: WheelEntity)
    @Upsert suspend fun upsertWheels(wheels: List<WheelEntity>)
    @Upsert suspend fun upsertOption(option: WheelOptionEntity)
    @Upsert suspend fun upsertOptions(options: List<WheelOptionEntity>)
    @Upsert suspend fun upsertRecord(record: MealRecordEntity)
    @Upsert suspend fun upsertRecords(records: List<MealRecordEntity>)
    @Upsert suspend fun upsertSettings(settings: CurrencySettingsEntity)
    @Upsert suspend fun upsertRate(rate: ExchangeRateSnapshotEntity)
    @Upsert suspend fun upsertRates(rates: List<ExchangeRateSnapshotEntity>)
    @Upsert suspend fun upsertBudgetRule(rule: BudgetRuleEntity)
    @Upsert suspend fun upsertBudgetRules(rules: List<BudgetRuleEntity>)

    @Update suspend fun updateOption(option: WheelOptionEntity)
    @Update suspend fun updateRecord(record: MealRecordEntity)

    @Delete suspend fun deleteWheel(wheel: WheelEntity)
    @Delete suspend fun deleteOption(option: WheelOptionEntity)
    @Delete suspend fun deleteRecord(record: MealRecordEntity)
    @Delete suspend fun deleteBudgetRule(rule: BudgetRuleEntity)

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertSettingsIfAbsent(settings: CurrencySettingsEntity = CurrencySettingsEntity())

    @Query("DELETE FROM wheels")
    suspend fun clearWheels()

    @Query("DELETE FROM wheel_options")
    suspend fun clearOptions()

    @Query("DELETE FROM meal_records")
    suspend fun clearRecords()

    @Query("DELETE FROM exchange_rate_snapshots")
    suspend fun clearRates()

    @Query("DELETE FROM budget_rules")
    suspend fun clearBudgetRules()

    @Transaction
    suspend fun replaceAll(
        wheels: List<WheelEntity>,
        options: List<WheelOptionEntity>,
        records: List<MealRecordEntity>,
        settings: CurrencySettingsEntity,
        rates: List<ExchangeRateSnapshotEntity>,
        budgetRules: List<BudgetRuleEntity>
    ) {
        clearBudgetRules()
        clearRates()
        clearRecords()
        clearOptions()
        clearWheels()
        upsertWheels(wheels)
        upsertOptions(options)
        upsertRecords(records)
        upsertSettings(settings)
        upsertRates(rates)
        upsertBudgetRules(budgetRules)
    }
}
