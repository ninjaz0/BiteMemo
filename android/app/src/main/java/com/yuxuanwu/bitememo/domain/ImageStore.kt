package com.yuxuanwu.bitememo.domain

import android.content.ContentResolver
import android.content.Context
import android.net.Uri
import java.io.File
import java.util.Base64
import java.util.UUID

class ImageStore(private val context: Context) {
    private val imageDir: File
        get() = File(context.filesDir, "images").also { it.mkdirs() }

    fun saveFromUri(uri: Uri): String? {
        val extension = context.contentResolver.extensionFor(uri)
        val relativePath = "images/${UUID.randomUUID()}.$extension"
        val target = File(context.filesDir, relativePath)
        target.parentFile?.mkdirs()
        return runCatching {
            context.contentResolver.openInputStream(uri)?.use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            } ?: return null
            relativePath
        }.getOrNull()
    }

    fun saveBase64(base64: String?, suggestedName: String = UUID.randomUUID().toString()): String? {
        if (base64.isNullOrBlank()) return null
        val safeName = suggestedName.replace(Regex("[^A-Za-z0-9_-]"), "_")
        val relativePath = "images/$safeName.jpg"
        val target = File(context.filesDir, relativePath)
        target.parentFile?.mkdirs()
        return runCatching {
            target.writeBytes(Base64.getDecoder().decode(base64))
            relativePath
        }.getOrNull()
    }

    fun base64For(relativePath: String?): String? {
        if (relativePath.isNullOrBlank()) return null
        val file = File(context.filesDir, relativePath)
        if (!file.exists()) return null
        return runCatching { Base64.getEncoder().encodeToString(file.readBytes()) }.getOrNull()
    }

    fun fileFor(relativePath: String?): File? {
        if (relativePath.isNullOrBlank()) return null
        val file = File(context.filesDir, relativePath)
        return file.takeIf { it.exists() }
    }

    fun allImageFiles(): List<File> = imageDir.walkTopDown().filter { it.isFile }.toList()

    private fun ContentResolver.extensionFor(uri: Uri): String {
        val mime = getType(uri).orEmpty()
        return when {
            mime.endsWith("png") -> "png"
            mime.endsWith("webp") -> "webp"
            else -> "jpg"
        }
    }
}
