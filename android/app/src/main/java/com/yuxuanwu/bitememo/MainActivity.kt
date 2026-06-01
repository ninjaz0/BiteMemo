package com.yuxuanwu.bitememo

import android.content.Intent
import android.os.Bundle
import androidx.activity.compose.setContent
import androidx.activity.viewModels
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.yuxuanwu.bitememo.system.DeepLinks
import com.yuxuanwu.bitememo.system.ShakeDetector
import com.yuxuanwu.bitememo.ui.BiteMemoRoot
import com.yuxuanwu.bitememo.ui.AppViewModel
import androidx.fragment.app.FragmentActivity

class MainActivity : FragmentActivity() {
    private val viewModel: AppViewModel by viewModels()
    private var startupRoute by mutableStateOf(DeepLinks.routeFor(null))
    private lateinit var shakeDetector: ShakeDetector

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        startupRoute = DeepLinks.routeFor(intent)
        shakeDetector = ShakeDetector(this) {
            viewModel.requestQuickSpin()
        }
        setContent {
            BiteMemoRoot(
                viewModel = viewModel,
                startupRoute = startupRoute
            )
        }
    }

    override fun onResume() {
        super.onResume()
        shakeDetector.start()
    }

    override fun onPause() {
        shakeDetector.stop()
        super.onPause()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        startupRoute = DeepLinks.routeFor(intent)
        if (intent.data?.host == "spin") viewModel.requestQuickSpin()
    }
}
