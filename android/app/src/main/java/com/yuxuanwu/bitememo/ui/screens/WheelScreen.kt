package com.yuxuanwu.bitememo.ui.screens

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Add
import androidx.compose.material.icons.outlined.Delete
import androidx.compose.material.icons.outlined.Edit
import androidx.compose.material.icons.outlined.Image
import androidx.compose.material.icons.outlined.Refresh
import androidx.compose.material.icons.outlined.Restaurant
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.AssistChip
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
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.yuxuanwu.bitememo.data.WheelOptionEntity
import com.yuxuanwu.bitememo.data.toJsonString
import com.yuxuanwu.bitememo.domain.supportedCurrencies
import com.yuxuanwu.bitememo.ui.AppViewModel
import com.yuxuanwu.bitememo.ui.SpinOutcome
import com.yuxuanwu.bitememo.ui.components.StoredImage
import com.yuxuanwu.bitememo.ui.components.WheelCanvas
import kotlinx.coroutines.launch
import java.io.File

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun WheelScreen(viewModel: AppViewModel) {
    val wheels by viewModel.wheels.collectAsStateWithLifecycle()
    val selectedWheel by viewModel.selectedWheel.collectAsStateWithLifecycle()
    val options by viewModel.optionsForSelectedWheel.collectAsStateWithLifecycle(initialValue = emptyList())
    val settings by viewModel.settings.collectAsStateWithLifecycle()
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val rotation = remember { Animatable(0f) }

    var outcome by remember { mutableStateOf<SpinOutcome?>(null) }
    var showAddOption by rememberSaveable { mutableStateOf(false) }
    var showAddWheel by rememberSaveable { mutableStateOf(false) }
    var editingImageOption by remember { mutableStateOf<WheelOptionEntity?>(null) }
    var editingOption by remember { mutableStateOf<WheelOptionEntity?>(null) }
    val imagePicker = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri: Uri? ->
        val option = editingImageOption
        if (uri != null && option != null) viewModel.attachImageToOption(option, uri)
        editingImageOption = null
    }

    fun launchSpin() {
        scope.launch {
            val next = viewModel.spin(rotation.value)
            if (next != null) {
                rotation.animateTo(
                    targetValue = next.targetRotationDegrees,
                    animationSpec = tween(next.durationMillis, easing = FastOutSlowInEasing)
                )
                outcome = next
            }
        }
    }

    LaunchedEffect(viewModel.quickSpinRequests) {
        viewModel.quickSpinRequests.collect { launchSpin() }
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        item {
            FlowRow(
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                wheels.forEach { wheel ->
                    FilterChip(
                        selected = selectedWheel?.id == wheel.id,
                        onClick = { viewModel.selectWheel(wheel.id) },
                        label = { Text(wheel.title) }
                    )
                }
                AssistChip(
                    onClick = { showAddWheel = true },
                    label = { Text("自定义") },
                    leadingIcon = { Icon(Icons.Outlined.Add, contentDescription = null) }
                )
            }
        }
        item {
            Card(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
                elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
            ) {
                Column(
                    modifier = Modifier.padding(14.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    WheelCanvas(
                        options = options.filter { it.isEnabled },
                        rotationDegrees = rotation.value,
                        modifier = Modifier.size(248.dp)
                    )
                    Spacer(Modifier.height(8.dp))
                    Text(
                        selectedWheel?.title ?: "转盘",
                        style = MaterialTheme.typography.titleLarge,
                        fontWeight = FontWeight.SemiBold
                    )
                    Text(
                        "摇一摇或点击按钮开转",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Spacer(Modifier.height(16.dp))
                    Button(
                        onClick = { launchSpin() },
                        enabled = options.any { it.isEnabled },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Icon(Icons.Outlined.Restaurant, contentDescription = null)
                        Spacer(Modifier.size(8.dp))
                        Text("开转")
                    }
                }
            }
        }
        item {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("转盘内容", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                TextButton(onClick = { showAddOption = true }) {
                    Icon(Icons.Outlined.Add, contentDescription = null)
                    Text("添加")
                }
            }
        }
        items(options, key = { it.id }) { option ->
            OptionRow(
                option = option,
                imageFile = File(context.filesDir, option.imagePath.orEmpty()).takeIf { option.imagePath != null },
                onToggle = { viewModel.updateOption(option.copy(isEnabled = it)) },
                onEdit = { editingOption = option },
                onDelete = { viewModel.deleteOption(option) },
                onImage = {
                    editingImageOption = option
                    imagePicker.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
                }
            )
        }
        item { Spacer(Modifier.height(20.dp)) }
    }

    if (showAddOption) {
        AddTextDialog(
            title = "添加食物",
            placeholder = "例如：番茄牛腩饭",
            onDismiss = { showAddOption = false },
            onConfirm = {
                viewModel.addOption(it)
                showAddOption = false
            }
        )
    }

    if (showAddWheel) {
        AddTextDialog(
            title = "新建转盘",
            placeholder = "例如：夜宵",
            onDismiss = { showAddWheel = false },
            onConfirm = {
                viewModel.addCustomWheel(it)
                showAddWheel = false
            }
        )
    }

    editingOption?.let { option ->
        OptionEditDialog(
            option = option,
            onDismiss = { editingOption = null },
            onSave = {
                viewModel.updateOption(it)
                editingOption = null
            }
        )
    }

    outcome?.let { result ->
        ResultSheet(
            result = result,
            imageFile = File(context.filesDir, result.option.imagePath.orEmpty()).takeIf { result.option.imagePath != null },
            defaultCurrency = settings.defaultEntryCurrency,
            onDismiss = { outcome = null },
            onAgain = {
                outcome = null
                launchSpin()
            },
            onConfirm = { amount, currency, note ->
                viewModel.confirmMeal(result, amount, currency, note)
                outcome = null
            }
        )
    }
}

@Composable
private fun OptionRow(
    option: WheelOptionEntity,
    imageFile: File?,
    onToggle: (Boolean) -> Unit,
    onEdit: () -> Unit,
    onDelete: () -> Unit,
    onImage: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surface),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Column(
            modifier = Modifier.padding(14.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                StoredImage(imageFile, Modifier.size(56.dp), option.title)
                Column(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(2.dp)
                ) {
                    Text(
                        option.title,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Medium,
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis
                    )
                    Text(
                        "权重 ${"%.1f".format(option.defaultWeight)} · 避重 ${option.avoidRepeatDays} 天",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
                Switch(checked = option.isEnabled, onCheckedChange = onToggle)
            }
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.End,
                verticalAlignment = Alignment.CenterVertically
            ) {
                IconButton(onClick = onEdit) {
                    Icon(Icons.Outlined.Edit, contentDescription = "编辑")
                }
                IconButton(onClick = onImage) {
                    Icon(Icons.Outlined.Image, contentDescription = "更换图片")
                }
                IconButton(onClick = onDelete) {
                    Icon(Icons.Outlined.Delete, contentDescription = "删除")
                }
            }
        }
    }
}

@Composable
private fun OptionEditDialog(
    option: WheelOptionEntity,
    onDismiss: () -> Unit,
    onSave: (WheelOptionEntity) -> Unit
) {
    var title by rememberSaveable(option.id) { mutableStateOf(option.title) }
    var weight by rememberSaveable(option.id) { mutableStateOf(option.defaultWeight.toString()) }
    var avoidDays by rememberSaveable(option.id) { mutableStateOf(option.avoidRepeatDays.toString()) }
    var tags by rememberSaveable(option.id) {
        mutableStateOf(option.tagsJson.trim('[', ']').replace("\"", ""))
    }
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("编辑食物") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                OutlinedTextField(value = title, onValueChange = { title = it }, label = { Text("名称") }, singleLine = true)
                OutlinedTextField(value = weight, onValueChange = { weight = it }, label = { Text("权重") }, singleLine = true)
                OutlinedTextField(value = avoidDays, onValueChange = { avoidDays = it }, label = { Text("避重天数") }, singleLine = true)
                OutlinedTextField(value = tags, onValueChange = { tags = it }, label = { Text("标签，用逗号分隔") })
            }
        },
        confirmButton = {
            TextButton(
                onClick = {
                    onSave(
                        option.copy(
                            title = title.trim().ifBlank { option.title },
                            defaultWeight = weight.toDoubleOrNull()?.coerceAtLeast(0.1) ?: option.defaultWeight,
                            avoidRepeatDays = avoidDays.toIntOrNull()?.coerceAtLeast(0) ?: option.avoidRepeatDays,
                            tagsJson = tags.split(",", "，").map { it.trim() }.filter { it.isNotEmpty() }.toJsonString()
                        )
                    )
                }
            ) {
                Text("保存")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("取消") }
        }
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun ResultSheet(
    result: SpinOutcome,
    imageFile: File?,
    defaultCurrency: String,
    onDismiss: () -> Unit,
    onAgain: () -> Unit,
    onConfirm: (String, String, String) -> Unit
) {
    var amount by rememberSaveable { mutableStateOf("") }
    var note by rememberSaveable { mutableStateOf("") }
    var currency by rememberSaveable { mutableStateOf(defaultCurrency) }
    var expanded by rememberSaveable { mutableStateOf(false) }
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    ModalBottomSheet(onDismissRequest = onDismiss, sheetState = sheetState) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .imePadding()
                .navigationBarsPadding()
                .padding(horizontal = 24.dp, vertical = 12.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            StoredImage(imageFile, Modifier.size(112.dp), result.option.title)
            Text(result.option.title, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.SemiBold)
            Text(
                "${result.wheel.title} · 候选 ${result.choice.candidateCount} 个",
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.fillMaxWidth()) {
                OutlinedTextField(
                    value = amount,
                    onValueChange = { amount = it },
                    label = { Text("金额") },
                    singleLine = true,
                    modifier = Modifier.weight(1f)
                )
                ExposedDropdownMenuBox(
                    expanded = expanded,
                    onExpandedChange = { expanded = !expanded },
                    modifier = Modifier.weight(1f)
                ) {
                    OutlinedTextField(
                        value = currency,
                        onValueChange = {},
                        readOnly = true,
                        label = { Text("币种") },
                        trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(expanded) },
                        modifier = Modifier
                            .menuAnchor(ExposedDropdownMenuAnchorType.PrimaryNotEditable)
                            .fillMaxWidth()
                    )
                    ExposedDropdownMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
                        supportedCurrencies.forEach {
                            DropdownMenuItem(
                                text = { Text(it) },
                                onClick = {
                                    currency = it
                                    expanded = false
                                }
                            )
                        }
                    }
                }
            }
            OutlinedTextField(
                value = note,
                onValueChange = { note = it },
                label = { Text("备注") },
                minLines = 1,
                modifier = Modifier.fillMaxWidth()
            )
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp), modifier = Modifier.fillMaxWidth()) {
                OutlinedButton(onClick = onAgain, modifier = Modifier.weight(1f)) {
                    Icon(Icons.Outlined.Refresh, contentDescription = null)
                    Spacer(Modifier.size(8.dp))
                    Text("再看看呢")
                }
                Button(onClick = { onConfirm(amount, currency, note) }, modifier = Modifier.weight(1f)) {
                    Text("就这个了！")
                }
            }
            Spacer(Modifier.height(18.dp))
        }
    }
}

@Composable
private fun AddTextDialog(
    title: String,
    placeholder: String,
    onDismiss: () -> Unit,
    onConfirm: (String) -> Unit
) {
    var text by rememberSaveable { mutableStateOf("") }
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(title) },
        text = {
            OutlinedTextField(
                value = text,
                onValueChange = { text = it },
                label = { Text(placeholder) },
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )
        },
        confirmButton = {
            TextButton(onClick = { onConfirm(text) }) { Text("保存") }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("取消") }
        }
    )
}
