package com.yuxuanwu.bitememo.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.graphics.withSave
import com.yuxuanwu.bitememo.data.WheelOptionEntity
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

@Composable
fun WheelCanvas(
    options: List<WheelOptionEntity>,
    rotationDegrees: Float,
    modifier: Modifier = Modifier
) {
    val palette = listOf(
        Color(0xFF0A84FF),
        Color(0xFFFF9F0A),
        Color(0xFF34C759),
        Color(0xFFFF453A),
        Color(0xFF5E5CE6),
        Color(0xFF64D2FF)
    )
    Canvas(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = 280.dp, max = 360.dp)
    ) {
        val side = min(size.width, size.height)
        val topLeft = Offset((size.width - side) / 2f, (size.height - side) / 2f)
        val segment = 360f / options.size.coerceAtLeast(1)
        rotate(rotationDegrees, pivot = center) {
            if (options.isEmpty()) {
                drawCircle(Color(0xFFF2F2F7), radius = side / 2f, center = center)
            } else {
                options.forEachIndexed { index, option ->
                    drawArc(
                        color = palette[index % palette.size],
                        startAngle = index * segment,
                        sweepAngle = segment,
                        useCenter = true,
                        topLeft = topLeft,
                        size = Size(side, side)
                    )
                    val angle = Math.toRadians((index * segment + segment / 2f).toDouble())
                    val radius = side * 0.31f
                    val x = center.x + cos(angle).toFloat() * radius
                    val y = center.y + sin(angle).toFloat() * radius
                    drawContext.canvas.nativeCanvas.apply {
                        val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
                            color = Color.White.toArgb()
                            textSize = 14.dp.toPx()
                            textAlign = android.graphics.Paint.Align.CENTER
                            isFakeBoldText = true
                        }
                        withSave {
                            rotate(index * segment + segment / 2f + 90f, x, y)
                            drawText(option.title.take(8), x, y, paint)
                        }
                    }
                }
            }
        }
        drawCircle(Color.White, radius = side * 0.12f, center = center)
        drawCircle(Color(0xFF0A84FF), radius = side * 0.065f, center = center)
        val pointer = android.graphics.Path().apply {
            moveTo(center.x, topLeft.y + 6f)
            lineTo(center.x - 12.dp.toPx(), topLeft.y + 34.dp.toPx())
            lineTo(center.x + 12.dp.toPx(), topLeft.y + 34.dp.toPx())
            close()
        }
        drawContext.canvas.nativeCanvas.drawPath(
            pointer,
            android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply { color = Color(0xFF1D1D1F).toArgb() }
        )
    }
}
