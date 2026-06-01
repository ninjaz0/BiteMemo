package com.yuxuanwu.bitememo.data

import kotlinx.serialization.encodeToString
import kotlinx.serialization.decodeFromString
import kotlinx.serialization.json.Json

val AppJson: Json = Json {
    encodeDefaults = true
    ignoreUnknownKeys = true
    prettyPrint = true
    explicitNulls = false
}

fun List<String>.toJsonString(): String = AppJson.encodeToString(this)

fun String.toStringList(): List<String> {
    return runCatching { AppJson.decodeFromString<List<String>>(this) }.getOrDefault(emptyList())
}
