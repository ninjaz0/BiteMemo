package com.yuxuanwu.bitememo

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onFirst
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class MainActivitySmokeTest {
    @get:Rule
    val compose = createAndroidComposeRule<MainActivity>()

    @Test
    fun mainTabsRenderAndNavigate() {
        compose.waitUntil(timeoutMillis = 10_000) {
            compose.onAllNodes(hasText("开转")).fetchSemanticsNodes().isNotEmpty()
        }
        compose.onNodeWithText("开转").assertIsDisplayed()

        compose.onAllNodes(hasText("统计") and hasClickAction()).onFirst().performClick()
        compose.onNodeWithText("总金额").assertIsDisplayed()

        compose.onAllNodes(hasText("历史") and hasClickAction()).onFirst().performClick()
        compose.onNodeWithText("搜索食物、备注、转盘、标签").assertIsDisplayed()
    }
}
