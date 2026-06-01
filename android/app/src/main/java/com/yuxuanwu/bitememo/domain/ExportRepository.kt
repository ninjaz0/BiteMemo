package com.yuxuanwu.bitememo.domain

import android.content.Context
import android.graphics.Paint
import android.graphics.pdf.PdfDocument
import com.yuxuanwu.bitememo.data.AppDao
import com.yuxuanwu.bitememo.data.MealRecordEntity
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

class ExportRepository(
    private val context: Context,
    private val dao: AppDao,
    private val backupRepository: BackupRepository,
    private val imageStore: ImageStore
) {
    suspend fun exportHistoryZip(): File {
        val exportDir = File(context.filesDir, "exports").also { it.mkdirs() }
        val stamp = SimpleDateFormat("yyyyMMdd-HHmmss", Locale.US).format(Date())
        val zip = File(exportDir, "食光记历史-$stamp.zip")
        val records = dao.getRecords()
        val json = backupRepository.exportJson()
        val csv = buildCsv(records)
        val pdf = buildPdf(records, File(exportDir, "history-$stamp.pdf"))

        ZipOutputStream(FileOutputStream(zip)).use { output ->
            output.putText("backup.json", json)
            output.putText("history.csv", csv)
            output.putFile("history.pdf", pdf)
            imageStore.allImageFiles().forEach { file ->
                output.putFile("images/${file.name}", file)
            }
        }
        return zip
    }

    private fun buildCsv(records: List<MealRecordEntity>): String {
        val header = listOf(
            "id", "date", "foodName", "wheelTitle", "mealSlot", "originalAmount", "originalCurrency",
            "convertedAmount", "statisticsCurrency", "exchangeRate", "exchangeRateDate", "exchangeRateSource",
            "rating", "tags", "note"
        )
        val rows = records.map { record ->
            listOf(
                record.id,
                InstantText.format(record.date),
                record.foodName,
                record.wheelTitle,
                record.mealSlotRaw,
                record.originalAmount?.toString().orEmpty(),
                record.originalCurrency,
                record.convertedAmount?.toString().orEmpty(),
                record.statisticsCurrency,
                record.exchangeRate?.toString().orEmpty(),
                record.exchangeRateDate?.let(InstantText::format).orEmpty(),
                record.exchangeRateSource.orEmpty(),
                record.rating.toString(),
                record.tagsJson,
                record.note
            ).joinToString(",") { it.csvEscape() }
        }
        return (listOf(header.joinToString(",")) + rows).joinToString("\n")
    }

    private fun buildPdf(records: List<MealRecordEntity>, file: File): File {
        val document = PdfDocument()
        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 20f
            isFakeBoldText = true
        }
        val bodyPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 12f
        }
        var pageNumber = 1
        var y = 48
        var page = document.startPage(PdfDocument.PageInfo.Builder(595, 842, pageNumber).create())
        page.canvas.drawText("食光记历史", 36f, y.toFloat(), titlePaint)
        y += 32
        records.forEachIndexed { index, record ->
            if (y > 790) {
                document.finishPage(page)
                pageNumber += 1
                y = 48
                page = document.startPage(PdfDocument.PageInfo.Builder(595, 842, pageNumber).create())
            }
            val amount = formatCurrency(record.convertedAmount, record.statisticsCurrency)
            val line = "${index + 1}. ${InstantText.format(record.date)}  ${record.foodName}  $amount"
            page.canvas.drawText(line.take(78), 36f, y.toFloat(), bodyPaint)
            y += 20
            if (record.note.isNotBlank()) {
                page.canvas.drawText("备注：${record.note}".take(78), 52f, y.toFloat(), bodyPaint)
                y += 20
            }
        }
        document.finishPage(page)
        file.outputStream().use { document.writeTo(it) }
        document.close()
        return file
    }

    private fun ZipOutputStream.putText(name: String, text: String) {
        putNextEntry(ZipEntry(name))
        write(text.toByteArray(Charsets.UTF_8))
        closeEntry()
    }

    private fun ZipOutputStream.putFile(name: String, file: File) {
        putNextEntry(ZipEntry(name))
        file.inputStream().use { it.copyTo(this) }
        closeEntry()
    }

    private fun String.csvEscape(): String {
        val escaped = replace("\"", "\"\"")
        return if (escaped.any { it == ',' || it == '\n' || it == '"' }) "\"$escaped\"" else escaped
    }
}

object InstantText {
    fun format(millis: Long): String = java.time.Instant.ofEpochMilli(millis).toString()
}
