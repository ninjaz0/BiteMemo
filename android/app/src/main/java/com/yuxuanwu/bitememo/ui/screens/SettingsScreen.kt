package com.yuxuanwu.bitememo.ui.screens

import android.Manifest
import android.content.Intent
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.ArrowBack
import androidx.compose.material.icons.outlined.FileDownload
import androidx.compose.material.icons.outlined.FileUpload
import androidx.compose.material.icons.outlined.Delete
import androidx.compose.material.icons.outlined.Lock
import androidx.compose.material.icons.outlined.Share
import androidx.compose.material.icons.outlined.Sync
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExposedDropdownMenuAnchorType
import androidx.compose.material3.ExposedDropdownMenuBox
import androidx.compose.material3.ExposedDropdownMenuDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.yuxuanwu.bitememo.domain.parseAmount
import com.yuxuanwu.bitememo.domain.supportedCurrencies
import com.yuxuanwu.bitememo.ui.AppViewModel

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen(
    viewModel: AppViewModel,
    onBack: () -> Unit
) {
    val settings by viewModel.settings.collectAsStateWithLifecycle()
    val budgetRules by viewModel.budgetRules.collectAsStateWithLifecycle()
    val context = LocalContext.current

    var defaultCurrencyExpanded by rememberSaveable { mutableStateOf(false) }
    var statsCurrencyExpanded by rememberSaveable { mutableStateOf(false) }
    var weeklyBudget by rememberSaveable(settings.weeklyBudgetAmount) { mutableStateOf(settings.weeklyBudgetAmount?.toString().orEmpty()) }
    var monthlyBudget by rememberSaveable(settings.monthlyBudgetAmount) { mutableStateOf(settings.monthlyBudgetAmount?.toString().orEmpty()) }
    var quarterlyBudget by rememberSaveable(settings.quarterlyBudgetAmount) { mutableStateOf(settings.quarterlyBudgetAmount?.toString().orEmpty()) }
    var manualBase by rememberSaveable { mutableStateOf("USD") }
    var manualTarget by rememberSaveable { mutableStateOf("CNY") }
    var manualRate by rememberSaveable { mutableStateOf("") }
    var ruleScope by rememberSaveable { mutableStateOf("wheel") }
    var ruleTarget by rememberSaveable { mutableStateOf("") }
    var ruleLimit by rememberSaveable { mutableStateOf("") }
    var ruleCurrency by rememberSaveable { mutableStateOf(settings.statisticsCurrency) }

    val exportBackupLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.CreateDocument("application/json")
    ) { uri ->
        if (uri != null) viewModel.exportBackupTo(uri)
    }
    val importBackupLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) viewModel.importBackupFrom(uri)
    }
    val notificationPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        viewModel.updateSettings(settings.copy(budgetAlertEnabled = granted))
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.spacedBy(12.dp)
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
                Text("设置", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.SemiBold)
            }
        }
        item {
            SettingsCard("货币与汇率") {
                CurrencyField(
                    label = "默认记账货币",
                    value = settings.defaultEntryCurrency,
                    expanded = defaultCurrencyExpanded,
                    onExpandedChange = { defaultCurrencyExpanded = it },
                    onSelected = {
                        defaultCurrencyExpanded = false
                        viewModel.updateSettings(settings.copy(defaultEntryCurrency = it))
                    }
                )
                CurrencyField(
                    label = "统计展示货币",
                    value = settings.statisticsCurrency,
                    expanded = statsCurrencyExpanded,
                    onExpandedChange = { statsCurrencyExpanded = it },
                    onSelected = {
                        statsCurrencyExpanded = false
                        viewModel.updateSettings(settings.copy(statisticsCurrency = it))
                    }
                )
                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                    Text("自动更新汇率", modifier = Modifier.weight(1f))
                    Switch(
                        checked = settings.autoUpdateRates,
                        onCheckedChange = { viewModel.updateSettings(settings.copy(autoUpdateRates = it)) }
                    )
                }
                OutlinedButton(onClick = { viewModel.refreshRates(true) }, modifier = Modifier.fillMaxWidth()) {
                    Icon(Icons.Outlined.Sync, contentDescription = null)
                    Text("立即更新 Frankfurter 汇率")
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                    OutlinedTextField(
                        value = manualBase,
                        onValueChange = { manualBase = it.uppercase().take(3) },
                        label = { Text("基准") },
                        singleLine = true,
                        modifier = Modifier.weight(1f)
                    )
                    OutlinedTextField(
                        value = manualTarget,
                        onValueChange = { manualTarget = it.uppercase().take(3) },
                        label = { Text("目标") },
                        singleLine = true,
                        modifier = Modifier.weight(1f)
                    )
                    OutlinedTextField(
                        value = manualRate,
                        onValueChange = { manualRate = it },
                        label = { Text("汇率") },
                        singleLine = true,
                        modifier = Modifier.weight(1f)
                    )
                }
                Button(
                    onClick = { viewModel.addManualRate(manualBase, manualTarget, manualRate) },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("保存手动汇率")
                }
            }
        }
        item {
            SettingsCard("预算") {
                BudgetField("周预算", weeklyBudget) { weeklyBudget = it }
                BudgetField("月预算", monthlyBudget) { monthlyBudget = it }
                BudgetField("季度预算", quarterlyBudget) { quarterlyBudget = it }
                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                    Text("预算提醒", modifier = Modifier.weight(1f))
                    Switch(
                        checked = settings.budgetAlertEnabled,
                        onCheckedChange = {
                            if (it && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                notificationPermissionLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
                            } else {
                                viewModel.updateSettings(settings.copy(budgetAlertEnabled = it))
                            }
                        }
                    )
                }
                Button(
                    onClick = {
                        viewModel.updateSettings(
                            settings.copy(
                                weeklyBudgetAmount = parseAmount(weeklyBudget),
                                monthlyBudgetAmount = parseAmount(monthlyBudget),
                                quarterlyBudgetAmount = parseAmount(quarterlyBudget)
                            )
                        )
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("保存预算")
                }
            }
        }
        item {
            SettingsCard("分类预算") {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                    listOf("wheel" to "转盘", "mealSlot" to "餐别", "tag" to "标签").forEach { (raw, title) ->
                        FilterChip(
                            selected = ruleScope == raw,
                            onClick = { ruleScope = raw },
                            label = { Text(title) }
                        )
                    }
                }
                OutlinedTextField(
                    value = ruleTarget,
                    onValueChange = { ruleTarget = it },
                    label = { Text("目标，例如 正常 / lunch / 省钱") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth()
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                    OutlinedTextField(
                        value = ruleLimit,
                        onValueChange = { ruleLimit = it },
                        label = { Text("月上限") },
                        singleLine = true,
                        modifier = Modifier.weight(1f)
                    )
                    OutlinedTextField(
                        value = ruleCurrency,
                        onValueChange = { ruleCurrency = it.uppercase().take(3) },
                        label = { Text("币种") },
                        singleLine = true,
                        modifier = Modifier.weight(1f)
                    )
                }
                Button(
                    onClick = {
                        viewModel.addBudgetRule(ruleScope, ruleTarget, ruleLimit, ruleCurrency)
                        ruleTarget = ""
                        ruleLimit = ""
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("添加分类预算")
                }
                budgetRules.forEach { rule ->
                    ListItem(
                        headlineContent = { Text("${scopeTitle(rule.scopeRaw)} · ${rule.targetValue.orEmpty()}") },
                        supportingContent = { Text("${rule.currency} ${"%.2f".format(rule.limitAmount)} / 月") },
                        trailingContent = {
                            IconButton(onClick = { viewModel.deleteBudgetRule(rule) }) {
                                Icon(Icons.Outlined.Delete, contentDescription = "删除")
                            }
                        }
                    )
                }
            }
        }
        item {
            SettingsCard("隐私与数据") {
                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                    Icon(Icons.Outlined.Lock, contentDescription = null)
                    Text("App Lock 隐私锁", modifier = Modifier.padding(start = 10.dp).weight(1f))
                    Switch(
                        checked = settings.appLockEnabled,
                        onCheckedChange = { viewModel.updateSettings(settings.copy(appLockEnabled = it)) }
                    )
                }
                OutlinedButton(
                    onClick = { exportBackupLauncher.launch("bitememo-backup.json") },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Icon(Icons.Outlined.FileDownload, contentDescription = null)
                    Text("导出完整备份 JSON")
                }
                OutlinedButton(
                    onClick = { importBackupLauncher.launch(arrayOf("application/json", "text/*", "*/*")) },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Icon(Icons.Outlined.FileUpload, contentDescription = null)
                    Text("导入备份")
                }
                Button(
                    onClick = {
                        viewModel.exportHistoryZip { file ->
                            val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
                            val share = Intent(Intent.ACTION_SEND).apply {
                                type = "application/zip"
                                putExtra(Intent.EXTRA_STREAM, uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            context.startActivity(Intent.createChooser(share, "分享食光历史"))
                        }
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Icon(Icons.Outlined.Share, contentDescription = null)
                    Text("一键导出历史 ZIP")
                }
                Text(
                    "数据默认保存在本机 Room 数据库和应用私有图片目录。汇率更新只发送币种代码；备份、导出和分享完全由系统文件选择器或分享面板控制。",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
        item { Spacer(Modifier.height(24.dp)) }
    }
}

private fun scopeTitle(scopeRaw: String): String = when (scopeRaw) {
    "wheel" -> "转盘"
    "mealSlot" -> "餐别"
    "tag" -> "标签"
    else -> scopeRaw
}

@Composable
private fun SettingsCard(title: String, content: @Composable ColumnScope.() -> Unit) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 20.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
            content()
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun CurrencyField(
    label: String,
    value: String,
    expanded: Boolean,
    onExpandedChange: (Boolean) -> Unit,
    onSelected: (String) -> Unit
) {
    ExposedDropdownMenuBox(
        expanded = expanded,
        onExpandedChange = onExpandedChange,
        modifier = Modifier.fillMaxWidth()
    ) {
        OutlinedTextField(
            value = value,
            onValueChange = {},
            readOnly = true,
            label = { Text(label) },
            trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(expanded) },
            modifier = Modifier
                .menuAnchor(ExposedDropdownMenuAnchorType.PrimaryNotEditable)
                .fillMaxWidth()
        )
        ExposedDropdownMenu(expanded = expanded, onDismissRequest = { onExpandedChange(false) }) {
            supportedCurrencies.forEach {
                DropdownMenuItem(text = { Text(it) }, onClick = { onSelected(it) })
            }
        }
    }
}

@Composable
private fun BudgetField(label: String, value: String, onChange: (String) -> Unit) {
    OutlinedTextField(
        value = value,
        onValueChange = onChange,
        label = { Text(label) },
        singleLine = true,
        modifier = Modifier.fillMaxWidth()
    )
}
