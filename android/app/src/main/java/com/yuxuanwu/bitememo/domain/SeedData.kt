package com.yuxuanwu.bitememo.domain

import com.yuxuanwu.bitememo.data.AppDao
import com.yuxuanwu.bitememo.data.CurrencySettingsEntity
import com.yuxuanwu.bitememo.data.WheelEntity
import com.yuxuanwu.bitememo.data.WheelOptionEntity
import com.yuxuanwu.bitememo.data.toJsonString

object SeedData {
    suspend fun ensureSeeded(dao: AppDao) {
        dao.insertSettingsIfAbsent(CurrencySettingsEntity())
        if (dao.getWheels().isNotEmpty()) return

        val now = System.currentTimeMillis()
        val wheels = listOf(
            WheelEntity(
                id = "feast",
                title = "大吃",
                kindRaw = WheelKind.Feast.raw,
                sortIndex = 0,
                themeHex = "#E8664A",
                smartAvoidRepeats = true,
                avoidRepeatDays = 3,
                createdAt = now,
                updatedAt = now
            ),
            WheelEntity(
                id = "normal",
                title = "正常",
                kindRaw = WheelKind.Normal.raw,
                sortIndex = 1,
                themeHex = "#4E9A8E",
                smartAvoidRepeats = true,
                avoidRepeatDays = 3,
                createdAt = now,
                updatedAt = now
            ),
            WheelEntity(
                id = "eco",
                title = "eco",
                kindRaw = WheelKind.Eco.raw,
                sortIndex = 2,
                themeHex = "#7A9B4F",
                smartAvoidRepeats = true,
                avoidRepeatDays = 1,
                createdAt = now,
                updatedAt = now
            )
        )
        dao.upsertWheels(wheels)
        dao.upsertOptions(
            defaultOptions("feast", listOf("火锅", "烤肉", "寿司", "小龙虾", "牛排", "泰餐"), 1.0, 7, "大吃") +
                defaultOptions("normal", listOf("盖饭", "面条", "饺子", "麻辣烫", "轻食碗", "汉堡"), 1.0, 0, "日常") +
                defaultOptions("eco", listOf("食堂", "便利店饭团", "自煮面", "鸡蛋三明治", "炒饭", "豆浆油条"), 1.15, 0, "省钱")
        )
    }

    private fun defaultOptions(
        wheelId: String,
        names: List<String>,
        weight: Double,
        avoidDays: Int,
        tag: String
    ): List<WheelOptionEntity> {
        val now = System.currentTimeMillis()
        return names.mapIndexed { index, title ->
            WheelOptionEntity(
                id = "$wheelId-$index",
                wheelId = wheelId,
                title = title,
                detail = "",
                tagsJson = listOf(tag).toJsonString(),
                defaultWeight = weight,
                isEnabled = true,
                avoidRepeatDays = avoidDays,
                sortIndex = index,
                createdAt = now,
                updatedAt = now
            )
        }
    }
}
