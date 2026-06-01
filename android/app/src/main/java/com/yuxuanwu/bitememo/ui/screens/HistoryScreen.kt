package com.yuxuanwu.bitememo.ui.screens

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.clickable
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
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.ArrowBack
import androidx.compose.material.icons.outlined.CameraAlt
import androidx.compose.material.icons.outlined.Search
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExposedDropdownMenuAnchorType
import androidx.compose.material3.ExposedDropdownMenuBox
import androidx.compose.material3.ExposedDropdownMenuDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.yuxuanwu.bitememo.data.MealRecordEntity
import com.yuxuanwu.bitememo.data.toStringList
import com.yuxuanwu.bitememo.domain.MealSlot
import com.yuxuanwu.bitememo.domain.formatCurrency
import com.yuxuanwu.bitememo.domain.supportedCurrencies
import com.yuxuanwu.bitememo.ui.AppViewModel
import com.yuxuanwu.bitememo.ui.components.StoredImage
import java.io.File
import java.text.SimpleDateFormat
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.Date
import java.util.Locale

private enum class DateFilter(val title: String) {
    All("全部日期"),
    Today("今天"),
    Week("本周"),
    Month("本月"),
    Year("今年")
}

private enum class AmountFilter(val title: String) {
    All("全部"),
    Filled("已填金额"),
    Pending("待补金额")
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
fun HistoryScreen(
    viewModel: AppViewModel,
    onOpenRecord: (String) -> Unit
) {
    val records by viewModel.records.collectAsStateWithLifecycle()
    val context = LocalContext.current
    var query by rememberSaveable { mutableStateOf("") }
    var dateFilter by rememberSaveable { mutableStateOf(DateFilter.All) }
    var amountFilter by rememberSaveable { mutableStateOf(AmountFilter.All) }
    var currencyFilter by rememberSaveable { mutableStateOf<String?>(null) }
    var wheelFilter by rememberSaveable { mutableStateOf<String?>(null) }
    var tagFilter by rememberSaveable { mutableStateOf<String?>(null) }

    val currencies = remember(records) { records.map { it.originalCurrency }.distinct().sorted() }
    val wheels = remember(records) { records.map { it.wheelTitle }.distinct().sorted() }
    val tags = remember(records) { records.flatMap { it.tagsJson.toStringList() }.distinct().sorted() }
    val filtered = records.filter { record ->
        val matchesQuery = query.isBlank() ||
            record.foodName.contains(query, ignoreCase = true) ||
            record.tagsJson.toStringList().any { it.contains(query, ignoreCase = true) } ||
            record.note.contains(query, ignoreCase = true) ||
            record.wheelTitle.contains(query, ignoreCase = true)
        val matchesDate = matchesDateFilter(record.date, dateFilter)
        val matchesAmount = when (amountFilter) {
            AmountFilter.All -> true
            AmountFilter.Filled -> record.originalAmount != null
            AmountFilter.Pending -> record.originalAmount == null
        }
        val matchesCurrency = currencyFilter == null || record.originalCurrency == currencyFilter
        val matchesWheel = wheelFilter == null || record.wheelTitle == wheelFilter
        val matchesTag = tagFilter == null || record.tagsJson.toStringList().contains(tagFilter)
        matchesQuery && matchesDate && matchesAmount && matchesCurrency && matchesWheel && matchesTag
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        item {
            OutlinedTextField(
                value = query,
                onValueChange = { query = it },
                leadingIcon = { Icon(Icons.Outlined.Search, contentDescription = null) },
                label = { Text("搜索食物、备注、转盘、标签") },
                singleLine = true,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 8.dp)
            )
        }
        item {
            FlowRow(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
                modifier = Modifier.padding(horizontal = 20.dp)
            ) {
                DateFilter.entries.forEach {
                    FilterChip(
                        selected = dateFilter == it,
                        onClick = { dateFilter = it },
                        label = { Text(it.title) }
                    )
                }
                AmountFilter.entries.forEach {
                    FilterChip(
                        selected = amountFilter == it,
                        onClick = { amountFilter = it },
                        label = { Text(it.title) }
                    )
                }
                currencies.forEach { currency ->
                    FilterChip(
                        selected = currencyFilter == currency,
                        onClick = { currencyFilter = if (currencyFilter == currency) null else currency },
                        label = { Text(currency) }
                    )
                }
                wheels.forEach { wheel ->
                    FilterChip(
                        selected = wheelFilter == wheel,
                        onClick = { wheelFilter = if (wheelFilter == wheel) null else wheel },
                        label = { Text(wheel) }
                    )
                }
                tags.forEach { tag ->
                    FilterChip(
                        selected = tagFilter == tag,
                        onClick = { tagFilter = if (tagFilter == tag) null else tag },
                        label = { Text("#$tag") }
                    )
                }
            }
        }
        if (filtered.isEmpty()) {
            item {
                Text(
                    "还没有符合条件的记录",
                    modifier = Modifier.padding(20.dp),
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        } else {
            items(filtered, key = { it.id }) { record ->
                RecordRow(
                    record = record,
                    imageFile = File(context.filesDir, record.imagePath.orEmpty()).takeIf { record.imagePath != null },
                    onClick = { onOpenRecord(record.id) }
                )
            }
        }
        item { Spacer(Modifier.height(20.dp)) }
    }
}

private fun matchesDateFilter(millis: Long, filter: DateFilter, zone: ZoneId = ZoneId.systemDefault()): Boolean {
    if (filter == DateFilter.All) return true
    val date = Instant.ofEpochMilli(millis).atZone(zone).toLocalDate()
    val today = LocalDate.now(zone)
    return when (filter) {
        DateFilter.All -> true
        DateFilter.Today -> date == today
        DateFilter.Week -> {
            val weekStart = today.minusDays((today.dayOfWeek.value - 1).toLong())
            date >= weekStart && date < weekStart.plusWeeks(1)
        }
        DateFilter.Month -> date.year == today.year && date.month == today.month
        DateFilter.Year -> date.year == today.year
    }
}

@Composable
private fun RecordRow(record: MealRecordEntity, imageFile: File?, onClick: () -> Unit) {
    Card(
        modifier = Modifier
            .padding(horizontal = 20.dp)
            .fillMaxWidth()
            .clickable(onClick = onClick),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        ListItem(
            leadingContent = { StoredImage(imageFile, Modifier.size(56.dp), record.foodName) },
            headlineContent = { Text(record.foodName, fontWeight = FontWeight.Medium) },
            supportingContent = {
                Text("${DateText.format(record.date)} · ${record.wheelTitle} · ${MealSlot.fromRaw(record.mealSlotRaw).displayName}")
            },
            trailingContent = {
                Text(formatCurrency(record.convertedAmount, record.statisticsCurrency), color = MaterialTheme.colorScheme.primary)
            }
        )
        if (record.note.isNotBlank()) {
            Text(
                record.note,
                modifier = Modifier.padding(start = 88.dp, end = 20.dp, bottom = 12.dp),
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HistoryDetailScreen(
    viewModel: AppViewModel,
    recordId: String,
    onBack: () -> Unit
) {
    val record by viewModel.recordFlow(recordId).collectAsStateWithLifecycle(initialValue = null)
    val context = LocalContext.current
    val current = record

    if (current == null) {
        Column(Modifier.fillMaxSize().padding(20.dp)) {
            IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Outlined.ArrowBack, contentDescription = "返回") }
            Text("记录不存在")
        }
        return
    }

    var amount by rememberSaveable(current.id, current.updatedAt) { mutableStateOf(current.originalAmount?.toString().orEmpty()) }
    var currency by rememberSaveable(current.id, current.updatedAt) { mutableStateOf(current.originalCurrency) }
    var note by rememberSaveable(current.id, current.updatedAt) { mutableStateOf(current.note) }
    var tags by rememberSaveable(current.id, current.updatedAt) { mutableStateOf(current.tagsJson.trim('[', ']').replace("\"", "")) }
    var rating by rememberSaveable(current.id, current.updatedAt) { mutableFloatStateOf(current.rating.toFloat()) }
    var currencyExpanded by rememberSaveable { mutableStateOf(false) }

    val imagePicker = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri: Uri? ->
        if (uri != null) viewModel.attachImageToRecord(current, uri)
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 12.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                IconButton(onClick = onBack) {
                    Icon(Icons.AutoMirrored.Outlined.ArrowBack, contentDescription = "返回")
                }
                Text(current.foodName, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.SemiBold)
            }
        }
        item {
            StoredImage(
                file = File(context.filesDir, current.imagePath.orEmpty()).takeIf { current.imagePath != null },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp),
                contentDescription = current.foodName
            )
        }
        item {
            OutlinedButton(
                onClick = { imagePicker.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp)
            ) {
                Icon(Icons.Outlined.CameraAlt, contentDescription = null)
                Spacer(Modifier.size(8.dp))
                Text("添加或更换餐照")
            }
        }
        item {
            Row(
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                modifier = Modifier.padding(horizontal = 20.dp)
            ) {
                OutlinedTextField(
                    value = amount,
                    onValueChange = { amount = it },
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
                        value = currency,
                        onValueChange = {},
                        readOnly = true,
                        label = { Text("币种") },
                        trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(currencyExpanded) },
                        modifier = Modifier
                            .menuAnchor(ExposedDropdownMenuAnchorType.PrimaryNotEditable)
                            .fillMaxWidth()
                    )
                    ExposedDropdownMenu(
                        expanded = currencyExpanded,
                        onDismissRequest = { currencyExpanded = false }
                    ) {
                        supportedCurrencies.forEach {
                            DropdownMenuItem(text = { Text(it) }, onClick = {
                                currency = it
                                currencyExpanded = false
                            })
                        }
                    }
                }
            }
        }
        item {
            Column(Modifier.padding(horizontal = 20.dp)) {
                Text("评分 ${rating.toInt()}", style = MaterialTheme.typography.labelLarge)
                Slider(value = rating, onValueChange = { rating = it }, valueRange = 0f..5f, steps = 4)
            }
        }
        item {
            OutlinedTextField(
                value = tags,
                onValueChange = { tags = it },
                label = { Text("标签，用逗号分隔") },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp)
            )
        }
        item {
            OutlinedTextField(
                value = note,
                onValueChange = { note = it },
                label = { Text("备注") },
                minLines = 4,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp)
            )
        }
        item {
            Button(
                onClick = {
                    viewModel.updateRecord(
                        record = current,
                        amountText = amount,
                        currency = currency,
                        note = note,
                        rating = rating.toInt(),
                        tags = tags.split(",", "，").map { it.trim() }.filter { it.isNotEmpty() }
                    )
                    onBack()
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp)
            ) {
                Text("保存记录")
            }
        }
        item { Spacer(Modifier.height(24.dp)) }
    }
}

object DateText {
    private val formatter = SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.CHINA)
    private val shortFormatter = SimpleDateFormat("MM-dd", Locale.CHINA)
    fun format(millis: Long): String = formatter.format(Date(millis))
    fun short(millis: Long): String = shortFormatter.format(Date(millis))
}
