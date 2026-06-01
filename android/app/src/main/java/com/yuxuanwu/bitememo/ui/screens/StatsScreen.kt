package com.yuxuanwu.bitememo.ui.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Sync
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DatePicker
import androidx.compose.material3.DatePickerDialog
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExposedDropdownMenuAnchorType
import androidx.compose.material3.ExposedDropdownMenuBox
import androidx.compose.material3.ExposedDropdownMenuDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberDatePickerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.yuxuanwu.bitememo.data.BudgetRuleEntity
import com.yuxuanwu.bitememo.data.MealRecordEntity
import com.yuxuanwu.bitememo.data.toStringList
import com.yuxuanwu.bitememo.domain.MealSlot
import com.yuxuanwu.bitememo.domain.PeriodRange
import com.yuxuanwu.bitememo.domain.StatsPeriod
import com.yuxuanwu.bitememo.domain.StatisticsCalculator
import com.yuxuanwu.bitememo.domain.StatisticsSummary
import com.yuxuanwu.bitememo.domain.formatCurrency
import com.yuxuanwu.bitememo.domain.supportedCurrencies
import com.yuxuanwu.bitememo.ui.AppViewModel
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId

@OptIn(ExperimentalLayoutApi::class, ExperimentalMaterial3Api::class)
@Composable
fun StatsScreen(viewModel: AppViewModel) {
    val summary by viewModel.statsSummary.collectAsStateWithLifecycle()
    val selectedPeriod by viewModel.selectedPeriod.collectAsStateWithLifecycle()
    val settings by viewModel.settings.collectAsStateWithLifecycle()
    val records by viewModel.records.collectAsStateWithLifecycle()
    val budgetRules by viewModel.budgetRules.collectAsStateWithLifecycle()
    val yearSummary = StatisticsCalculator.summarize(records, StatsPeriod.Year)
    val zone = ZoneId.systemDefault()
    var customStart by rememberSaveable {
        mutableLongStateOf(LocalDate.now(zone).withDayOfMonth(1).atStartOfDay(zone).toInstant().toEpochMilli())
    }
    var customEnd by rememberSaveable {
        mutableLongStateOf(LocalDate.now(zone).atTime(23, 59, 59).atZone(zone).toInstant().toEpochMilli())
    }
    var pickingStart by rememberSaveable { mutableStateOf(false) }
    var pickingEnd by rememberSaveable { mutableStateOf(false) }
    val pending = viewModel.pendingAmountRecords(summary)
    var batchAmount by rememberSaveable { mutableStateOf("") }
    var batchCurrency by rememberSaveable { mutableStateOf(settings.defaultEntryCurrency) }
    var currencyExpanded by rememberSaveable { mutableStateOf(false) }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            FlowRow(
                modifier = Modifier.padding(horizontal = 20.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                StatsPeriod.entries.forEach {
                    FilterChip(
                        selected = selectedPeriod == it,
                        onClick = {
                            if (it == StatsPeriod.Custom) {
                                viewModel.setCustomRange(customStart, customEnd)
                            } else {
                                viewModel.selectPeriod(it)
                            }
                        },
                        label = { Text(it.displayName) }
                    )
                }
            }
        }
        if (selectedPeriod == StatsPeriod.Custom) {
            item {
                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
                ) {
                    Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text("自定义周期", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                        Row(horizontalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.fillMaxWidth()) {
                            OutlinedButton(onClick = { pickingStart = true }, modifier = Modifier.weight(1f)) {
                                Text("开始 ${DateText.short(customStart)}")
                            }
                            OutlinedButton(onClick = { pickingEnd = true }, modifier = Modifier.weight(1f)) {
                                Text("结束 ${DateText.short(customEnd)}")
                            }
                        }
                    }
                }
            }
        }
        item {
            Row(
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                modifier = Modifier.padding(horizontal = 20.dp)
            ) {
                StatCard("总金额", formatCurrency(summary.totalAmount, settings.statisticsCurrency), Modifier.weight(1f))
                StatCard("次数", "${summary.count}", Modifier.weight(1f))
            }
        }
        item {
            Row(
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                modifier = Modifier.padding(horizontal = 20.dp)
            ) {
                StatCard("均价", formatCurrency(summary.averageAmount, settings.statisticsCurrency), Modifier.weight(1f))
                StatCard("eco 次数", "${summary.ecoCount}", Modifier.weight(1f))
            }
        }
        item {
            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("趋势", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                    TrendChart(summary)
                    Text(
                        "最常吃：${summary.mostFrequentFood ?: "暂无"} · 上期对比 ${"%.1f".format(summary.previousDelta * 100)}%",
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
        item {
            BudgetOverviewCards(
                records = records,
                weeklyBudget = settings.weeklyBudgetAmount,
                monthlyBudget = settings.monthlyBudgetAmount,
                quarterlyBudget = settings.quarterlyBudgetAmount,
                currency = settings.statisticsCurrency
            )
        }
        item {
            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("年度食光报告", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                    Text("今年已记录 ${yearSummary.count} 餐，总花费 ${formatCurrency(yearSummary.totalAmount, settings.statisticsCurrency)}")
                    Text(
                        "最常吃：${yearSummary.mostFrequentFood ?: "暂无"} · eco ${yearSummary.ecoCount} 次",
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
        item {
            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("数据提醒", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                    Text("待补金额 ${summary.missingAmountCount} 条 · 待换算 ${summary.missingRateCount} 条")
                    Text(
                        "币种分布：" + summary.currencyDistribution.entries.joinToString(" · ") { "${it.key} ${it.value}" }.ifBlank { "暂无" },
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    OutlinedButton(onClick = { viewModel.refreshRates(force = true) }) {
                        Icon(Icons.Outlined.Sync, contentDescription = null)
                        Text("更新汇率")
                    }
                }
            }
        }
        if (budgetRules.isNotEmpty()) {
            item {
                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
                ) {
                    Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text("分类预算", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                        budgetRules.filter { it.isEnabled }.forEach { rule ->
                            val scoped = records.filter { summary.period.contains(it.date) && matchesBudgetRule(it, rule) }
                            val spent = scoped.mapNotNull { it.convertedAmount }.sum()
                            val ratio = spent / rule.limitAmount.coerceAtLeast(0.01)
                            Text(
                                "${ruleLabel(rule)}：${formatCurrency(spent, settings.statisticsCurrency)} / ${rule.currency} ${"%.2f".format(rule.limitAmount)}",
                                color = if (ratio >= 1.0) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurface
                            )
                        }
                    }
                }
            }
        }
        if (pending.isNotEmpty()) {
            item {
                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                    elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
                ) {
                    Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Text("批量补金额", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            OutlinedTextField(
                                value = batchAmount,
                                onValueChange = { batchAmount = it },
                                label = { Text("金额") },
                                singleLine = true,
                                modifier = Modifier.weight(1f)
                            )
                            ExposedDropdownMenuBox(
                                expanded = currencyExpanded,
                                onExpandedChange = { currencyExpanded = !currencyExpanded },
                                modifier = Modifier.weight(1f)
                            ) {
                                OutlinedTextField(
                                    value = batchCurrency,
                                    onValueChange = {},
                                    readOnly = true,
                                    label = { Text("币种") },
                                    trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(currencyExpanded) },
                                    modifier = Modifier
                                        .menuAnchor(ExposedDropdownMenuAnchorType.PrimaryNotEditable)
                                        .fillMaxWidth()
                                )
                                ExposedDropdownMenu(expanded = currencyExpanded, onDismissRequest = { currencyExpanded = false }) {
                                    supportedCurrencies.forEach {
                                        DropdownMenuItem(text = { Text(it) }, onClick = {
                                            batchCurrency = it
                                            currencyExpanded = false
                                        })
                                    }
                                }
                            }
                        }
                        Button(
                            onClick = { viewModel.fillPendingAmounts(pending, batchAmount, batchCurrency) },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text("补录当前周期 ${pending.size} 条")
                        }
                    }
                }
            }
            items(pending.take(5), key = { it.id }) {
                Text(
                    "${DateText.format(it.date)} · ${it.foodName}",
                    modifier = Modifier.padding(horizontal = 28.dp),
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
        item { Spacer(Modifier.height(24.dp)) }
    }

    if (pickingStart) {
        val pickerState = rememberDatePickerState(initialSelectedDateMillis = customStart)
        DatePickerDialog(
            onDismissRequest = { pickingStart = false },
            confirmButton = {
                TextButton(
                    onClick = {
                        pickerState.selectedDateMillis?.let {
                            customStart = startOfDayMillis(it, zone)
                            viewModel.setCustomRange(customStart, customEnd)
                        }
                        pickingStart = false
                    }
                ) { Text("确定") }
            },
            dismissButton = { TextButton(onClick = { pickingStart = false }) { Text("取消") } }
        ) {
            DatePicker(state = pickerState)
        }
    }

    if (pickingEnd) {
        val pickerState = rememberDatePickerState(initialSelectedDateMillis = customEnd)
        DatePickerDialog(
            onDismissRequest = { pickingEnd = false },
            confirmButton = {
                TextButton(
                    onClick = {
                        pickerState.selectedDateMillis?.let {
                            customEnd = endOfDayMillis(it, zone)
                            viewModel.setCustomRange(customStart, customEnd)
                        }
                        pickingEnd = false
                    }
                ) { Text("确定") }
            },
            dismissButton = { TextButton(onClick = { pickingEnd = false }) { Text("取消") } }
        ) {
            DatePicker(state = pickerState)
        }
    }
}

@Composable
private fun BudgetOverviewCards(
    records: List<MealRecordEntity>,
    weeklyBudget: Double?,
    monthlyBudget: Double?,
    quarterlyBudget: Double?,
    currency: String
) {
    val zone = ZoneId.systemDefault()
    val quarterRange = currentQuarterRange(zone)
    val items = listOfNotNull(
        weeklyBudget?.let { "本周预算" to (it to StatisticsCalculator.summarize(records, StatsPeriod.Week).totalAmount) },
        monthlyBudget?.let { "本月预算" to (it to StatisticsCalculator.summarize(records, StatsPeriod.Month).totalAmount) },
        quarterlyBudget?.let {
            "本季预算" to (it to records.filter { record -> quarterRange.contains(record.date) }.mapNotNull { record -> record.convertedAmount }.sum())
        }
    )
    if (items.isEmpty()) return
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text("预算进度", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            items.forEach { (label, pair) ->
                val (limit, spent) = pair
                val ratio = (spent / limit.coerceAtLeast(0.01)).coerceAtLeast(0.0)
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text("$label：${formatCurrency(spent, currency)} / ${formatCurrency(limit, currency)}")
                    LinearProgressIndicator(
                        progress = { ratio.toFloat().coerceIn(0f, 1f) },
                        modifier = Modifier.fillMaxWidth(),
                        color = if (ratio >= 1.0) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary
                    )
                }
            }
        }
    }
}

private fun matchesBudgetRule(record: MealRecordEntity, rule: BudgetRuleEntity): Boolean {
    val target = rule.targetValue.orEmpty()
    return when (rule.scopeRaw) {
        "wheel" -> record.wheelTitle == target || record.wheelKindRaw == target
        "mealSlot" -> record.mealSlotRaw == target || MealSlot.fromRaw(record.mealSlotRaw).displayName == target
        "tag" -> record.tagsJson.toStringList().any { it == target }
        else -> false
    }
}

private fun ruleLabel(rule: BudgetRuleEntity): String {
    val scope = when (rule.scopeRaw) {
        "wheel" -> "转盘"
        "mealSlot" -> "餐别"
        "tag" -> "标签"
        else -> rule.scopeRaw
    }
    return "$scope · ${rule.targetValue.orEmpty()}"
}

private fun currentQuarterRange(zone: ZoneId): PeriodRange {
    val today = LocalDate.now(zone)
    val firstMonth = ((today.monthValue - 1) / 3) * 3 + 1
    val start = LocalDate.of(today.year, firstMonth, 1)
    val end = start.plusMonths(3).minusDays(1)
    return PeriodRange(
        startMillis = start.atStartOfDay(zone).toInstant().toEpochMilli(),
        endMillis = end.atTime(23, 59, 59).atZone(zone).toInstant().toEpochMilli(),
        label = "本季"
    )
}

private fun startOfDayMillis(millis: Long, zone: ZoneId): Long {
    return Instant.ofEpochMilli(millis).atZone(zone).toLocalDate().atStartOfDay(zone).toInstant().toEpochMilli()
}

private fun endOfDayMillis(millis: Long, zone: ZoneId): Long {
    return Instant.ofEpochMilli(millis).atZone(zone).toLocalDate().atTime(23, 59, 59).atZone(zone).toInstant().toEpochMilli()
}

@Composable
private fun StatCard(title: String, value: String, modifier: Modifier = Modifier) {
    Card(
        modifier = modifier,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(title, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Text(value, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.SemiBold)
        }
    }
}

@Composable
private fun TrendChart(summary: StatisticsSummary) {
    val points = summary.trend
    Canvas(
        modifier = Modifier
            .fillMaxWidth()
            .height(160.dp)
    ) {
        if (points.isEmpty()) {
            drawLine(
                color = Color(0xFFD1D1D6),
                start = Offset(0f, size.height / 2f),
                end = Offset(size.width, size.height / 2f),
                strokeWidth = 3f
            )
            return@Canvas
        }
        val max = points.maxOf { it.amount }.coerceAtLeast(1.0)
        val step = if (points.size == 1) size.width else size.width / (points.size - 1)
        val path = Path()
        points.forEachIndexed { index, point ->
            val x = step * index
            val y = size.height - (point.amount / max).toFloat() * (size.height - 16f) - 8f
            if (index == 0) path.moveTo(x, y) else path.lineTo(x, y)
            drawCircle(Color(0xFF0A84FF), radius = 5f, center = Offset(x, y))
        }
        drawPath(path, color = Color(0xFF0A84FF), style = androidx.compose.ui.graphics.drawscope.Stroke(width = 4f))
    }
}
