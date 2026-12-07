package com.widucorp.widu.presentation.component

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.platform.LocalContext
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.widucorp.widu.data.service.HeartRateForegroundService
import com.widucorp.widu.presentation.MainViewModel
import com.widucorp.widu.presentation.model.UiModel.Companion.toUiModel

@Composable
fun WidyuScreen(mainViewModel: MainViewModel = hiltViewModel()) {
    val context = LocalContext.current

    PermissionGate(
        onAllGranted = {
            mainViewModel.checkSupported()
            context.startForegroundService(HeartRateForegroundService.newIntent(context))
        },
    ) {
        val uiState by mainViewModel.uiState.collectAsStateWithLifecycle()
        HeartRateScreen(uiState.toUiModel())
    }
}
