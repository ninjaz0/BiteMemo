package com.yuxuanwu.bitememo.ui

import android.os.Build
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.Typography
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.material3.dynamicLightColorScheme

private val Blue = Color(0xFF0A84FF)
private val Green = Color(0xFF2DA44E)
private val Orange = Color(0xFFFF9F0A)

private val LightColors: ColorScheme = lightColorScheme(
    primary = Blue,
    onPrimary = Color.White,
    secondary = Green,
    tertiary = Orange,
    background = Color.White,
    onBackground = Color(0xFF1D1D1F),
    surface = Color.White,
    onSurface = Color(0xFF1D1D1F),
    surfaceVariant = Color(0xFFF2F2F7),
    outline = Color(0xFFD1D1D6)
)

@Composable
fun BiteMemoTheme(content: @Composable () -> Unit) {
    val colorScheme = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !isSystemInDarkTheme()) {
        dynamicLightColorScheme(LocalContext.current).copy(background = Color.White, surface = Color.White)
    } else {
        LightColors
    }
    MaterialTheme(
        colorScheme = colorScheme,
        typography = Typography(),
        shapes = Shapes(),
        content = content
    )
}
