package com.yuxuanwu.bitememo.system

import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import androidx.core.net.toUri
import com.yuxuanwu.bitememo.MainActivity
import com.yuxuanwu.bitememo.R

object AppShortcuts {
    fun publish(context: Context) {
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return
        val spin = ShortcutInfo.Builder(context, "dynamic_spin")
            .setShortLabel("开转")
            .setLongLabel("随机决定这一餐")
            .setIcon(Icon.createWithResource(context, R.drawable.ic_shortcut_spin))
            .setIntent(Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                data = "bitememo://spin".toUri()
            })
            .build()
        val history = ShortcutInfo.Builder(context, "dynamic_history")
            .setShortLabel("历史")
            .setLongLabel("查看食光历史")
            .setIcon(Icon.createWithResource(context, R.drawable.ic_shortcut_history))
            .setIntent(Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                data = "bitememo://history".toUri()
            })
            .build()
        manager.dynamicShortcuts = listOf(spin, history)
        manager.reportShortcutUsed("dynamic_spin")
    }
}
