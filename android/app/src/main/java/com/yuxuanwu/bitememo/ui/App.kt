package com.yuxuanwu.bitememo.ui

import android.widget.Toast
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.BarChart
import androidx.compose.material.icons.outlined.History
import androidx.compose.material.icons.outlined.RestaurantMenu
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Button
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.Alignment
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.yuxuanwu.bitememo.system.DeepLinks
import com.yuxuanwu.bitememo.system.BiometricGate
import com.yuxuanwu.bitememo.ui.screens.HistoryDetailScreen
import com.yuxuanwu.bitememo.ui.screens.HistoryScreen
import com.yuxuanwu.bitememo.ui.screens.SettingsScreen
import com.yuxuanwu.bitememo.ui.screens.StatsScreen
import com.yuxuanwu.bitememo.ui.screens.WheelScreen
import androidx.fragment.app.FragmentActivity

private data class TabItem(
    val route: String,
    val title: String,
    val icon: androidx.compose.ui.graphics.vector.ImageVector
)

private val tabs = listOf(
    TabItem(DeepLinks.WHEEL, "转盘", Icons.Outlined.RestaurantMenu),
    TabItem(DeepLinks.STATS, "统计", Icons.Outlined.BarChart),
    TabItem(DeepLinks.HISTORY, "历史", Icons.Outlined.History)
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BiteMemoRoot(
    viewModel: AppViewModel,
    startupRoute: String
) {
    BiteMemoTheme {
        val navController = rememberNavController()
        val context = LocalContext.current
        val settings by viewModel.settings.collectAsStateWithLifecycle()
        var unlocked by rememberSaveable(settings.appLockEnabled) { mutableStateOf(!settings.appLockEnabled) }
        var handledStartupRoute by rememberSaveable { mutableStateOf(startupRoute) }
        val currentBackStack by navController.currentBackStackEntryAsState()
        val currentRoute = currentBackStack?.destination?.route.orEmpty()
        val messages = viewModel.messages

        LaunchedEffect(startupRoute, currentRoute) {
            if (currentRoute.isNotBlank() &&
                startupRoute != handledStartupRoute &&
                startupRoute in tabs.map { it.route } &&
                currentRoute.substringBefore("/") != startupRoute
            ) {
                navController.navigate(startupRoute) {
                    popUpTo(DeepLinks.WHEEL) { saveState = true }
                    launchSingleTop = true
                    restoreState = true
                }
                handledStartupRoute = startupRoute
            }
        }
        LaunchedEffect(messages) {
            messages.collect { Toast.makeText(context, it.text, Toast.LENGTH_SHORT).show() }
        }

        if (settings.appLockEnabled && !unlocked) {
            LockScreen {
                val activity = context as? FragmentActivity
                if (activity != null && BiometricGate.canAuthenticate(activity)) {
                    BiometricGate.authenticate(activity, onSuccess = { unlocked = true }, onFailure = {})
                } else {
                    unlocked = true
                }
            }
            return@BiteMemoTheme
        }

        Scaffold(
            topBar = {
                TopAppBar(
                    title = { Text(titleFor(currentRoute)) },
                    colors = TopAppBarDefaults.topAppBarColors(containerColor = androidx.compose.ui.graphics.Color.White),
                    actions = {
                        IconButton(onClick = { navController.navigate(DeepLinks.SETTINGS) }) {
                            Icon(Icons.Outlined.Settings, contentDescription = "设置")
                        }
                    }
                )
            },
            bottomBar = {
                if (currentRoute.substringBefore("/") in tabs.map { it.route }) {
                    NavigationBar(containerColor = androidx.compose.ui.graphics.Color.White) {
                        tabs.forEach { tab ->
                            val selected = currentRoute.substringBefore("/") == tab.route
                            NavigationBarItem(
                                selected = selected,
                                onClick = {
                                    navController.navigate(tab.route) {
                                        popUpTo(navController.graph.startDestinationId) { saveState = true }
                                        launchSingleTop = true
                                        restoreState = true
                                    }
                                },
                                icon = { Icon(tab.icon, contentDescription = tab.title) },
                                label = { Text(tab.title) }
                            )
                        }
                    }
                }
            }
        ) { padding ->
            NavHost(
                navController = navController,
                startDestination = startupRoute.takeIf { it in tabs.map { tab -> tab.route } } ?: DeepLinks.WHEEL,
                modifier = Modifier.padding(padding)
            ) {
                composable(DeepLinks.WHEEL) {
                    WheelScreen(viewModel = viewModel)
                }
                composable(DeepLinks.STATS) {
                    StatsScreen(viewModel = viewModel)
                }
                composable(DeepLinks.HISTORY) {
                    HistoryScreen(
                        viewModel = viewModel,
                        onOpenRecord = { navController.navigate("detail/$it") }
                    )
                }
                composable(DeepLinks.SETTINGS) {
                    SettingsScreen(viewModel = viewModel, onBack = { navController.popBackStack() })
                }
                composable(
                    route = "detail/{recordId}",
                    arguments = listOf(navArgument("recordId") { type = NavType.StringType })
                ) { entry ->
                    val id = entry.arguments?.getString("recordId").orEmpty()
                    HistoryDetailScreen(viewModel = viewModel, recordId = id, onBack = { navController.popBackStack() })
                }
            }
        }
    }
}

@Composable
private fun LockScreen(onUnlock: () -> Unit) {
    Column(
        modifier = Modifier.fillMaxSize(),
        verticalArrangement = Arrangement.Center,
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Icon(Icons.Outlined.Settings, contentDescription = null, modifier = Modifier.size(48.dp))
        Text("食光记已锁定")
        Button(onClick = onUnlock, modifier = Modifier.padding(top = 16.dp)) {
            Text("解锁")
        }
    }
}

private fun titleFor(route: String): String {
    return when (route.substringBefore("/")) {
        DeepLinks.WHEEL -> "食光记"
        DeepLinks.STATS -> "统计"
        DeepLinks.HISTORY -> "历史"
        DeepLinks.SETTINGS -> "设置"
        "detail" -> "记录详情"
        else -> "食光记"
    }
}
