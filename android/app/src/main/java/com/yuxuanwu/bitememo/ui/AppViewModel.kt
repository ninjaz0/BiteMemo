package com.yuxuanwu.bitememo.ui

import android.app.Application
import android.net.Uri
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.yuxuanwu.bitememo.BiteMemoApplication
import com.yuxuanwu.bitememo.data.CurrencySettingsEntity
import com.yuxuanwu.bitememo.data.BudgetRuleEntity
import com.yuxuanwu.bitememo.data.ExchangeRateSnapshotEntity
import com.yuxuanwu.bitememo.data.MealRecordEntity
import com.yuxuanwu.bitememo.data.WheelEntity
import com.yuxuanwu.bitememo.data.WheelOptionEntity
import com.yuxuanwu.bitememo.data.toJsonString
import com.yuxuanwu.bitememo.data.toStringList
import com.yuxuanwu.bitememo.domain.ConversionResult
import com.yuxuanwu.bitememo.domain.CurrencyConverter
import com.yuxuanwu.bitememo.domain.MealSlot
import com.yuxuanwu.bitememo.domain.PeriodRange
import com.yuxuanwu.bitememo.domain.RandomChoice
import com.yuxuanwu.bitememo.domain.SeedData
import com.yuxuanwu.bitememo.domain.StatsPeriod
import com.yuxuanwu.bitememo.domain.StatisticsCalculator
import com.yuxuanwu.bitememo.domain.StatisticsSummary
import com.yuxuanwu.bitememo.domain.WheelRandomizer
import com.yuxuanwu.bitememo.domain.WheelSpinPlanner
import com.yuxuanwu.bitememo.domain.parseAmount
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.flow.flatMapLatest
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import kotlinx.coroutines.ExperimentalCoroutinesApi
import java.io.File

data class SpinOutcome(
    val wheel: WheelEntity,
    val option: WheelOptionEntity,
    val choice: RandomChoice,
    val targetRotationDegrees: Float,
    val durationMillis: Int
)

data class ToastMessage(val text: String)

@OptIn(ExperimentalCoroutinesApi::class)
class AppViewModel(application: Application) : AndroidViewModel(application) {
    private val container = (application as BiteMemoApplication).container
    private val dao = container.dao
    private val selectedWheelId = MutableStateFlow<String?>(null)
    private val period = MutableStateFlow(StatsPeriod.Month)
    private val customRange = MutableStateFlow<PeriodRange?>(null)

    val quickSpinRequests = MutableSharedFlow<Unit>(extraBufferCapacity = 1)
    val messages = MutableSharedFlow<ToastMessage>(extraBufferCapacity = 8)

    val wheels = dao.observeWheels().stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())
    val records = dao.observeRecords().stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())
    val settings = dao.observeSettings()
        .map { it ?: CurrencySettingsEntity() }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), CurrencySettingsEntity())
    val rates = dao.observeRates().stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())
    val budgetRules = dao.observeBudgetRules().stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    val selectedPeriod = period.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), StatsPeriod.Month)

    val selectedWheel = combine(wheels, selectedWheelId) { wheelList, id ->
        wheelList.firstOrNull { it.id == id } ?: wheelList.firstOrNull()
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), null)

    val optionsForSelectedWheel: Flow<List<WheelOptionEntity>> = selectedWheel
        .filterNotNull()
        .flatMapLatest { dao.observeOptionsForWheel(it.id) }

    val statsSummary = combine(records, selectedPeriod, customRange) { recordList, selected, range ->
        if (selected == StatsPeriod.Custom && range != null) {
            StatisticsCalculator.summarize(recordList, range, StatsPeriod.Custom)
        } else {
            StatisticsCalculator.summarize(recordList, selected)
        }
    }.stateIn(
        viewModelScope,
        SharingStarted.WhileSubscribed(5_000),
        StatisticsCalculator.summarize(emptyList(), StatsPeriod.Month)
    )

    init {
        viewModelScope.launch {
            SeedData.ensureSeeded(dao)
            container.exchangeRateRepository.refreshIfNeeded(force = false)
        }
        viewModelScope.launch {
            wheels.collect { wheelList ->
                if (selectedWheelId.value == null && wheelList.isNotEmpty()) {
                    selectedWheelId.value = wheelList.first().id
                }
            }
        }
    }

    fun selectWheel(id: String) {
        selectedWheelId.value = id
    }

    fun selectPeriod(newPeriod: StatsPeriod) {
        period.value = newPeriod
    }

    fun setCustomRange(startMillis: Long, endMillis: Long) {
        customRange.value = PeriodRange(
            startMillis = minOf(startMillis, endMillis),
            endMillis = maxOf(startMillis, endMillis),
            label = "自定义"
        )
        period.value = StatsPeriod.Custom
    }

    fun requestQuickSpin() {
        quickSpinRequests.tryEmit(Unit)
    }

    suspend fun spin(currentRotationDegrees: Float = 0f): SpinOutcome? {
        val wheel = selectedWheel.value ?: return null
        val options = dao.getOptionsForWheel(wheel.id).sortedBy { it.sortIndex }
        val enabledOptions = options.filter { it.isEnabled }
        val choice = WheelRandomizer.pick(wheel, options, dao.getRecords()) ?: return null
        val selectedIndex = enabledOptions.indexOfFirst { it.id == choice.option.id }
        if (selectedIndex < 0) return null
        val plan = WheelSpinPlanner.plan(enabledOptions.size, selectedIndex, currentRotationDegrees)
        return SpinOutcome(wheel, choice.option, choice, plan.targetRotationDegrees, plan.durationMillis)
    }

    fun confirmMeal(
        outcome: SpinOutcome,
        amountText: String,
        currency: String,
        note: String = ""
    ) {
        viewModelScope.launch {
            val now = System.currentTimeMillis()
            val settingsNow = dao.getSettings() ?: CurrencySettingsEntity()
            val amount = parseAmount(amountText)
            val conversion = amount?.let {
                CurrencyConverter.convert(it, currency, settingsNow.statisticsCurrency, dao.getRates())
            }
            val record = MealRecordEntity(
                foodName = outcome.option.title,
                wheelTitle = outcome.wheel.title,
                wheelKindRaw = outcome.wheel.kindRaw,
                wheelId = outcome.wheel.id,
                optionId = outcome.option.id,
                date = now,
                mealSlotRaw = MealSlot.current().raw,
                originalAmount = amount,
                originalCurrency = currency,
                convertedAmount = conversion?.amount ?: amount?.takeIf { currency == settingsNow.statisticsCurrency },
                statisticsCurrency = settingsNow.statisticsCurrency,
                exchangeRate = conversion?.rate,
                exchangeRateDate = conversion?.rateDate,
                exchangeRateSource = conversion?.source,
                exchangeRateIsManual = conversion?.isManual ?: false,
                note = note,
                tagsJson = outcome.option.tagsJson,
                createdAt = now,
                updatedAt = now
            )
            dao.upsertRecord(record)
            messages.emit(ToastMessage("已写入历史"))
        }
    }

    fun addOption(title: String) {
        val trimmed = title.trim()
        if (trimmed.isBlank()) return
        viewModelScope.launch {
            val wheel = selectedWheel.value ?: return@launch
            val sort = dao.getOptionsForWheel(wheel.id).size
            dao.upsertOption(WheelOptionEntity(wheelId = wheel.id, title = trimmed, sortIndex = sort))
            messages.emit(ToastMessage("已添加到${wheel.title}"))
        }
    }

    fun updateOption(option: WheelOptionEntity) {
        viewModelScope.launch {
            dao.upsertOption(option.copy(updatedAt = System.currentTimeMillis()))
        }
    }

    fun deleteOption(option: WheelOptionEntity) {
        viewModelScope.launch { dao.deleteOption(option) }
    }

    fun addCustomWheel(title: String) {
        val trimmed = title.trim()
        if (trimmed.isBlank()) return
        viewModelScope.launch {
            val sort = dao.getWheels().size
            val wheel = WheelEntity(
                title = trimmed,
                kindRaw = "custom",
                sortIndex = sort,
                themeHex = "#0A84FF"
            )
            dao.upsertWheel(wheel)
            selectedWheelId.value = wheel.id
        }
    }

    fun updateRecord(
        record: MealRecordEntity,
        amountText: String,
        currency: String,
        note: String,
        rating: Int,
        tags: List<String>
    ) {
        viewModelScope.launch {
            val settingsNow = dao.getSettings() ?: CurrencySettingsEntity()
            val amount = parseAmount(amountText)
            val conversion: ConversionResult? = amount?.let {
                CurrencyConverter.convert(it, currency, settingsNow.statisticsCurrency, dao.getRates())
            }
            dao.upsertRecord(
                record.copy(
                    originalAmount = amount,
                    originalCurrency = currency,
                    convertedAmount = conversion?.amount ?: amount?.takeIf { currency == settingsNow.statisticsCurrency },
                    statisticsCurrency = settingsNow.statisticsCurrency,
                    exchangeRate = conversion?.rate,
                    exchangeRateDate = conversion?.rateDate,
                    exchangeRateSource = conversion?.source,
                    exchangeRateIsManual = conversion?.isManual ?: false,
                    note = note,
                    rating = rating,
                    tagsJson = tags.toJsonString(),
                    updatedAt = System.currentTimeMillis()
                )
            )
            messages.emit(ToastMessage("已保存"))
        }
    }

    fun attachImageToRecord(record: MealRecordEntity, uri: Uri) {
        viewModelScope.launch {
            val path = container.imageStore.saveFromUri(uri) ?: return@launch
            dao.upsertRecord(record.copy(imagePath = path, updatedAt = System.currentTimeMillis()))
            messages.emit(ToastMessage("图片已添加"))
        }
    }

    fun attachImageToOption(option: WheelOptionEntity, uri: Uri) {
        viewModelScope.launch {
            val path = container.imageStore.saveFromUri(uri) ?: return@launch
            dao.upsertOption(option.copy(imagePath = path, updatedAt = System.currentTimeMillis()))
            messages.emit(ToastMessage("选项图片已更新"))
        }
    }

    fun recordFlow(id: String): Flow<MealRecordEntity?> = records.map { list -> list.firstOrNull { it.id == id } }

    fun refreshRates(force: Boolean = true) {
        viewModelScope.launch {
            val result = container.exchangeRateRepository.refreshIfNeeded(force)
            messages.emit(
                ToastMessage(
                    result.fold(
                        onSuccess = { "汇率已更新 $it 条" },
                        onFailure = { "汇率更新失败，继续使用缓存" }
                    )
                )
            )
        }
    }

    fun updateSettings(settings: CurrencySettingsEntity) {
        viewModelScope.launch { dao.upsertSettings(settings) }
    }

    fun addManualRate(base: String, target: String, rateText: String) {
        val rate = parseAmount(rateText) ?: return
        if (base == target) return
        viewModelScope.launch {
            dao.upsertRate(
                ExchangeRateSnapshotEntity(
                    baseCurrency = base,
                    targetCurrency = target,
                    rate = rate,
                    rateDate = System.currentTimeMillis(),
                    source = "手动",
                    isManual = true
                )
            )
            messages.emit(ToastMessage("手动汇率已保存"))
        }
    }

    fun exportBackupTo(uri: Uri) {
        viewModelScope.launch {
            runCatching {
                val json = container.backupRepository.exportJson()
                getApplication<Application>().contentResolver.openOutputStream(uri)?.use {
                    it.write(json.toByteArray(Charsets.UTF_8))
                } ?: error("无法写入文件")
            }.onSuccess {
                messages.emit(ToastMessage("备份已导出"))
            }.onFailure {
                messages.emit(ToastMessage("导出失败：${it.message.orEmpty()}"))
            }
        }
    }

    fun importBackupFrom(uri: Uri) {
        viewModelScope.launch {
            runCatching {
                val json = getApplication<Application>().contentResolver.openInputStream(uri)?.use {
                    it.readBytes().toString(Charsets.UTF_8)
                } ?: error("无法读取文件")
                container.backupRepository.importJson(json, replaceAll = false)
            }.onSuccess {
                messages.emit(ToastMessage("已导入备份"))
            }.onFailure {
                messages.emit(ToastMessage("导入失败：${it.message.orEmpty()}"))
            }
        }
    }

    fun exportHistoryZip(onReady: (File) -> Unit) {
        viewModelScope.launch {
            runCatching { container.exportRepository.exportHistoryZip() }
                .onSuccess {
                    messages.emit(ToastMessage("历史包已生成"))
                    onReady(it)
                }
                .onFailure { messages.emit(ToastMessage("历史导出失败：${it.message.orEmpty()}")) }
        }
    }

    fun pendingAmountRecords(summary: StatisticsSummary): List<MealRecordEntity> {
        return records.value.filter { summary.period.contains(it.date) && it.originalAmount == null }
    }

    fun fillPendingAmounts(records: List<MealRecordEntity>, amountText: String, currency: String) {
        val amount = parseAmount(amountText) ?: return
        viewModelScope.launch {
            val settingsNow = dao.getSettings() ?: CurrencySettingsEntity()
            val ratesNow = dao.getRates()
            records.forEach { record ->
                val conversion = CurrencyConverter.convert(amount, currency, settingsNow.statisticsCurrency, ratesNow)
                dao.upsertRecord(
                    record.copy(
                        originalAmount = amount,
                        originalCurrency = currency,
                        convertedAmount = conversion?.amount ?: amount.takeIf { currency == settingsNow.statisticsCurrency },
                        statisticsCurrency = settingsNow.statisticsCurrency,
                        exchangeRate = conversion?.rate,
                        exchangeRateDate = conversion?.rateDate,
                        exchangeRateSource = conversion?.source,
                        exchangeRateIsManual = conversion?.isManual ?: false,
                        updatedAt = System.currentTimeMillis()
                    )
                )
            }
            messages.emit(ToastMessage("已补录 ${records.size} 条金额"))
        }
    }

    fun addBudgetRule(scopeRaw: String, targetValue: String, amountText: String, currency: String) {
        val amount = parseAmount(amountText) ?: return
        if (targetValue.isBlank()) return
        viewModelScope.launch {
            dao.upsertBudgetRule(
                BudgetRuleEntity(
                    scopeRaw = scopeRaw,
                    targetValue = targetValue.trim(),
                    limitAmount = amount,
                    currency = currency
                )
            )
            messages.emit(ToastMessage("分类预算已添加"))
        }
    }

    fun deleteBudgetRule(rule: BudgetRuleEntity) {
        viewModelScope.launch {
            dao.deleteBudgetRule(rule)
            messages.emit(ToastMessage("分类预算已删除"))
        }
    }
}
