package com.yuxuanwu.bitememo.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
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
    Canvas(modifier = modifier) {
        val pointerGutter = 26.dp.toPx()
        val side = min(size.width, size.height - pointerGutter)
        val topLeft = Offset(
            (size.width - side) / 2f,
            pointerGutter + (size.height - pointerGutter - side) / 2f
        )
        val wheelCenter = Offset(topLeft.x + side / 2f, topLeft.y + side / 2f)
        val segment = 360f / options.size.coerceAtLeast(1)
        drawCircle(Color(0xFFF5F5F7), radius = side / 2f, center = wheelCenter)
        rotate(rotationDegrees, pivot = wheelCenter) {
            if (options.isEmpty()) {
                drawCircle(Color(0xFFE5E5EA), radius = side / 2f, center = wheelCenter)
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
                    drawArc(
                        color = Color.White.copy(alpha = 0.75f),
                        startAngle = index * segment,
                        sweepAngle = segment,
                        useCenter = true,
                        topLeft = topLeft,
                        size = Size(side, side),
                        style = Stroke(width = 1.dp.toPx())
                    )
                    val angle = Math.toRadians((index * segment + segment / 2f).toDouble())
                    val radius = side * 0.33f
                    val x = wheelCenter.x + cos(angle).toFloat() * radius
                    val y = wheelCenter.y + sin(angle).toFloat() * radius
                    drawContext.canvas.nativeCanvas.apply {
                        val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
                            color = Color.White.toArgb()
                            textSize = 13.dp.toPx()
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
        drawCircle(
            Color.White.copy(alpha = 0.9f),
            radius = side / 2f,
            center = wheelCenter,
            style = Stroke(width = 2.dp.toPx())
        )
        drawCircle(Color.White, radius = side * 0.12f, center = wheelCenter)
        drawCircle(Color(0xFF0A84FF), radius = side * 0.065f, center = wheelCenter)
        drawPointer(wheelTop = topLeft.y, centerX = wheelCenter.x)
    }
}

private fun androidx.compose.ui.graphics.drawscope.DrawScope.drawPointer(wheelTop: Float, centerX: Float) {
    val headRadius = 7.dp.toPx()
    val headCenterY = wheelTop - 13.dp.toPx()
    val baseY = headCenterY + 5.dp.toPx()
    val tipY = wheelTop + 5.dp.toPx()
    val needle = android.graphics.Path().apply {
        moveTo(centerX, tipY)
        lineTo(centerX - 4.dp.toPx(), baseY)
        cubicTo(
            centerX - 2.5.dp.toPx(),
            baseY - 2.dp.toPx(),
            centerX + 2.5.dp.toPx(),
            baseY - 2.dp.toPx(),
            centerX + 4.dp.toPx(),
            baseY
        )
        close()
    }
    val needleShadow = android.graphics.Path(needle).apply { offset(0f, 1.5.dp.toPx()) }

    drawContext.canvas.nativeCanvas.apply {
        drawPath(
            needleShadow,
            android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
                color = Color(0x22000000).toArgb()
            }
        )
        drawCircle(
            centerX,
            headCenterY + 1.5.dp.toPx(),
            headRadius,
            android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
                color = Color(0x22000000).toArgb()
            }
        )
        drawPath(
            needle,
            android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
                color = Color(0xFF0A84FF).toArgb()
            }
        )
        drawCircle(
            centerX,
            headCenterY,
            headRadius,
            android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
                color = Color(0xFF0A84FF).toArgb()
            }
        )
        drawCircle(
            centerX,
            headCenterY,
            headRadius,
            android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.White.toArgb()
                style = android.graphics.Paint.Style.STROKE
                strokeWidth = 2.dp.toPx()
            }
        )
        drawCircle(
            centerX - 2.dp.toPx(),
            headCenterY - 2.dp.toPx(),
            2.dp.toPx(),
            android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
                color = Color(0x66FFFFFF).toArgb()
            }
        )
    }
}
